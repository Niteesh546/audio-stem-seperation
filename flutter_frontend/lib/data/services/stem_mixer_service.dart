import 'dart:async';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

/// Multi-track stem mixer with rock-solid synchronization.
///
/// Core design principles:
/// - All state transitions (play/pause/seek) go through a single serialized
///   command queue so operations never overlap.
/// - Seek during playback does NOT pause/restart — just_audio handles live
///   seeking natively, eliminating audible glitches.
/// - Drift correction uses simple position-snap instead of speed-nudge to
///   avoid pitch artifacts and feedback loops.
class StemMixerService {
  final Map<String, AudioPlayer> _players = {};
  final Map<String, double> _volumes = {};
  final Map<String, double> _preMuteVolumes = {};

  bool _isPlaying = false;
  bool _isSeeking = false;
  double _currentTime = 0;
  double _duration = 0;
  double _playbackSpeed = 1.0;

  bool _loopActive = false;
  double _loopStart = 0;
  double _loopEnd = 0;

  Timer? _tickTimer;
  Timer? _metronomeTimer;
  bool _metronomeActive = false;
  double _metronomeBpm = 120;

  /// Serializes all transport commands (play/pause/seek) so they never overlap.
  Completer<void>? _commandLock;

  /// Pending seek target — set when a seek arrives while another is in-flight.
  double? _pendingSeekTarget;

  final _stateController = StreamController<MixerState>.broadcast();

  Stream<MixerState> get stateStream => _stateController.stream;
  bool get isPlaying => _isPlaying;
  double get currentTime => _currentTime;
  double get duration => _duration;

  // ─── Loading ──────────────────────────────────────────────────────────

  /// Load all stems from URL map.
  Future<void> loadStems(
    Map<String, String> stemUrls, {
    void Function(int loaded, int total)? onProgress,
  }) async {
    _stopMetronome();
    await _disposePlayers();
    _isPlaying = false;
    _isSeeking = false;
    _currentTime = 0;
    _duration = 0;
    _commandLock = null;
    _pendingSeekTarget = null;
    _emitState();

    final entries = stemUrls.entries.toList();
    int loaded = 0;

    for (final entry in entries) {
      final player = AudioPlayer();
      final audioSource = _audioSourceFor(entry.value);

      await player.setAudioSource(audioSource);
      _players[entry.key] = player;
      _volumes[entry.key] = 1.0;

      if (player.duration != null) {
        final d = player.duration!.inMilliseconds / 1000.0;
        if (d > _duration) _duration = d;
      }

      loaded++;
      onProgress?.call(loaded, entries.length);
    }

    _emitState();
  }

  // ─── Transport commands (serialized) ──────────────────────────────────

  /// Play all stems synchronized.
  Future<void> play() async {
    if (_players.isEmpty) return;
    await _runExclusive(() => _doPlay());
  }

  /// Pause all stems.
  Future<void> pause() async {
    await _runExclusive(() => _doPause());
  }

  /// Seek all stems to [seconds]. Multiple rapid calls are coalesced.
  Future<void> seek(double seconds) async {
    if (_players.isEmpty) return;

    // If a command is already in-flight, just record the desired position.
    if (_commandLock != null && !_commandLock!.isCompleted) {
      _pendingSeekTarget = seconds;
      _currentTime = seconds;
      _emitState();
      return;
    }

    await _runExclusive(() => _doSeek(seconds));
  }

  // ─── Internal transport implementations ───────────────────────────────

  Future<void> _doPlay() async {
    if (_players.isEmpty) return;

    final players = _players.values.toList();
    final position = Duration(milliseconds: (_currentTime * 1000).round());

    // 1. Ensure all players are paused and at the same speed.
    await Future.wait(players.map((p) => p.pause()));
    await Future.wait(players.map((p) => p.setSpeed(_playbackSpeed)));

    // 2. Seek all to the exact same position.
    await Future.wait(players.map((p) => p.seek(position)));

    // 3. Start all players in a tight loop — fire-and-forget.
    //    player.play() returns a future that completes when playback *ends*,
    //    NOT when it starts — so we must NOT await it.
    for (final player in players) {
      player.play(); // fire-and-forget
    }

    _isPlaying = true;
    _startTick();
    _syncMetronome();
    _emitState();
  }

  Future<void> _doPause() async {
    _isPlaying = false;
    _stopTick();

    final players = _players.values.toList();
    // Pause all simultaneously.
    await Future.wait(players.map((p) => p.pause()));

    // Snapshot the reference position so all players agree when we resume.
    if (players.isNotEmpty) {
      _currentTime = players.first.position.inMilliseconds / 1000.0;
    }

    // No re-seek needed — the next play() call will align all players
    // to _currentTime before starting playback.

    _syncMetronome();
    _emitState();
  }

  Future<void> _doSeek(double seconds) async {
    if (_players.isEmpty) return;

    _isSeeking = true;
    _currentTime = seconds;
    final position = Duration(milliseconds: (seconds * 1000).round());
    final players = _players.values.toList();

    // Seek all players simultaneously. just_audio handles seeking during
    // active playback natively — no need to pause and restart.
    await Future.wait(players.map((p) => p.seek(position)));

    _isSeeking = false;
    _emitState();
  }

  /// Runs [action] exclusively — only one transport command at a time.
  /// After completion, drains any pending seek that arrived during execution.
  Future<void> _runExclusive(Future<void> Function() action) async {
    // Wait for any in-flight command to finish.
    while (_commandLock != null && !_commandLock!.isCompleted) {
      await _commandLock!.future;
    }

    final completer = Completer<void>();
    _commandLock = completer;

    try {
      await action();
    } finally {
      completer.complete();
    }

    // After the lock is released, drain any pending seek that arrived
    // while we were busy. This ensures seeks aren't silently dropped
    // when they arrive during play() or pause() commands.
    if (_pendingSeekTarget != null) {
      final target = _pendingSeekTarget!;
      _pendingSeekTarget = null;
      await _runExclusive(() => _doSeek(target));
    }
  }

  // ─── Volume / Mute / Solo ─────────────────────────────────────────────

  /// Set volume for a specific stem (0.0 to 1.0).
  void setVolume(String stemName, double volume) {
    _volumes[stemName] = volume;
    _players[stemName]?.setVolume(volume);
    _emitState();
  }

  /// Get current volume of a stem.
  double getVolume(String stemName) => _volumes[stemName] ?? 1.0;

  /// Toggle mute for a stem, preserving the previous volume level.
  void toggleMute(String stemName) {
    final current = _volumes[stemName] ?? 1.0;
    if (current > 0) {
      // Muting — save current volume before zeroing.
      _preMuteVolumes[stemName] = current;
      setVolume(stemName, 0.0);
    } else {
      // Unmuting — restore the saved volume (default 1.0 if none saved).
      final restored = _preMuteVolumes.remove(stemName) ?? 1.0;
      setVolume(stemName, restored);
    }
  }

  /// Solo a stem (mute all others).
  void solo(String stemName) {
    final isSoloed = _volumes.entries.every(
      (e) => e.key == stemName ? e.value > 0 : e.value == 0,
    );

    for (final key in _players.keys) {
      if (isSoloed) {
        setVolume(key, 1.0);
      } else {
        setVolume(key, key == stemName ? 1.0 : 0.0);
      }
    }
  }

  // ─── Speed ────────────────────────────────────────────────────────────

  /// Set playback speed for all stems.
  void setSpeed(double speed) {
    _playbackSpeed = speed;
    for (final player in _players.values) {
      player.setSpeed(speed);
    }
    _syncMetronome();
    _emitState();
  }

  // ─── Loop ─────────────────────────────────────────────────────────────

  /// Set loop points.
  void setLoop(double start, double end, bool active) {
    _loopActive = active;
    _loopStart = start;
    _loopEnd = end;
    _emitState();
  }

  // ─── Metronome ────────────────────────────────────────────────────────

  /// Enable or disable a simple audible click synced to the current BPM.
  void setMetronome({required bool active, required double bpm}) {
    _metronomeActive = active;
    _metronomeBpm = bpm > 0 ? bpm : 120;
    _syncMetronome();
    _emitState();
  }

  // ─── Tick timer & drift correction ────────────────────────────────────

  void _startTick() {
    _stopTick();
    // 100ms interval (10 FPS) — sufficient for a seek bar, reduces UI jank
    // compared to the previous 50ms (20 FPS) which caused excessive rebuilds.
    _tickTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_isPlaying || _players.isEmpty) return;

      // Don't overwrite _currentTime while a seek is in progress —
      // the reference player may not have reached the new position yet.
      if (!_isSeeking) {
        final reference = _players.values.first;
        final pos = reference.position.inMilliseconds / 1000.0;
        _currentTime = pos;
      }

      // Gentle drift correction — snap position only, no speed manipulation.
      _correctDrift();

      // Handle loop boundary.
      if (_loopActive && _loopEnd > 0 && _currentTime >= _loopEnd) {
        _loopSeek(_loopStart);
        return;
      }

      // Handle end of track.
      if (_currentTime >= _duration && _duration > 0) {
        pause();
        _currentTime = 0;
        _seekAllQuiet(Duration.zero);
        return;
      }

      _emitState();
    });
  }

  /// Simple position-only drift correction.
  ///
  /// If any player drifts more than 30ms from the reference player,
  /// it is snapped back with a seek. No speed manipulation — this avoids
  /// the pitch artifacts and feedback loops of the speed-nudge approach.
  void _correctDrift() {
    if (_players.length < 2) return;

    final reference = _players.values.first;

    // Skip correction if reference player is buffering — position unreliable.
    if (reference.processingState == ProcessingState.buffering ||
        reference.processingState == ProcessingState.loading) {
      return;
    }

    final refMs = reference.position.inMilliseconds;

    for (final player in _players.values.skip(1)) {
      // Skip players that are buffering — their position is unreliable.
      if (player.processingState == ProcessingState.buffering ||
          player.processingState == ProcessingState.loading) {
        continue;
      }

      final driftMs = (player.position.inMilliseconds - refMs).abs();
      if (driftMs > 30) {
        player.seek(reference.position);
      }
    }
  }

  /// Lightweight seek for loop boundaries — doesn't go through the full
  /// command queue to avoid audible gaps.
  void _loopSeek(double seconds) {
    if (_players.isEmpty) return;
    _currentTime = seconds;
    final position = Duration(milliseconds: (seconds * 1000).round());
    // Seek all players as fast as possible — they're still playing.
    for (final player in _players.values) {
      player.seek(position);
    }
    _emitState();
  }

  /// Seek all players without touching play state (for end-of-track reset).
  void _seekAllQuiet(Duration position) {
    for (final player in _players.values) {
      player.seek(position);
    }
  }

  void _stopTick() {
    _tickTimer?.cancel();
    _tickTimer = null;
  }

  // ─── Metronome internals ──────────────────────────────────────────────

  void _syncMetronome() {
    if (_metronomeActive && _isPlaying) {
      _startMetronome();
    } else {
      _stopMetronome();
    }
  }

  void _startMetronome() {
    _stopMetronome();
    final rawMs = ((60000 / _metronomeBpm) / _playbackSpeed).round();
    final intervalMs = rawMs < 120 ? 120 : rawMs;

    SystemSound.play(SystemSoundType.click);
    _metronomeTimer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => SystemSound.play(SystemSoundType.click),
    );
  }

  void _stopMetronome() {
    _metronomeTimer?.cancel();
    _metronomeTimer = null;
  }

  // ─── State emission ───────────────────────────────────────────────────

  void _emitState() {
    if (_stateController.isClosed) return;
    _stateController.add(
      MixerState(
        isPlaying: _isPlaying,
        currentTime: _currentTime,
        duration: _duration,
        volumes: Map.from(_volumes),
        isLoopActive: _loopActive,
        loopStart: _loopStart,
        loopEnd: _loopEnd,
        speed: _playbackSpeed,
      ),
    );
  }

  // ─── Audio source helper ──────────────────────────────────────────────

  AudioSource _audioSourceFor(String source) {
    final uri = Uri.tryParse(source);
    final isRemote =
        source.startsWith('http://') || source.startsWith('https://');

    if (isRemote) {
      return AudioSource.uri(
        Uri.parse(source),
        headers: {'ngrok-skip-browser-warning': 'true'},
      );
    }

    if (uri != null && uri.scheme == 'file') {
      return AudioSource.uri(uri);
    }

    return AudioSource.uri(Uri.file(source));
  }

  // ─── Lifecycle ────────────────────────────────────────────────────────

  Future<void> _disposePlayers() async {
    _stopTick();
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
    _volumes.clear();
    _preMuteVolumes.clear();
  }

  /// Clean up all players.
  Future<void> dispose() async {
    _isPlaying = false;
    _stopMetronome();
    await _disposePlayers();
  }

  /// Dispose the state stream.
  void disposeStream() {
    _stateController.close();
  }
}

class MixerState {
  final bool isPlaying;
  final double currentTime;
  final double duration;
  final Map<String, double> volumes;
  final bool isLoopActive;
  final double loopStart;
  final double loopEnd;
  final double speed;

  MixerState({
    required this.isPlaying,
    required this.currentTime,
    required this.duration,
    required this.volumes,
    required this.isLoopActive,
    required this.loopStart,
    required this.loopEnd,
    required this.speed,
  });
}
