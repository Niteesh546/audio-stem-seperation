import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import '../../data/models/song.dart';
import '../../data/repositories/song_repository.dart';
import '../../data/services/download_service.dart';
import '../../data/services/stem_mixer_service.dart';

const _notProvided = Object();

// ─── Repository Provider ───
final songRepositoryProvider = Provider<SongRepository>((ref) {
  return SongRepository();
});

// ─── Offline Download Provider ───
final downloadServiceProvider = Provider<DownloadService>((ref) {
  return DownloadService();
});

// ─── Mixer Service Provider ───
final stemMixerProvider = Provider<StemMixerService>((ref) {
  final mixer = StemMixerService();
  ref.onDispose(() {
    mixer.dispose();
    mixer.disposeStream();
  });
  return mixer;
});

// ─── Mixer State Stream ───
final mixerStateProvider = StreamProvider<MixerState>((ref) {
  final mixer = ref.watch(stemMixerProvider);
  return mixer.stateStream;
});

// ─── Library State ───
class LibraryState {
  final List<Song> songs;
  final bool isLoading;
  final bool isOnline;
  final Set<String> downloadingIds;
  final Map<String, double> downloadProgress;
  final String? error;

  const LibraryState({
    this.songs = const [],
    this.isLoading = false,
    this.isOnline = true,
    this.downloadingIds = const {},
    this.downloadProgress = const {},
    this.error,
  });

  LibraryState copyWith({
    List<Song>? songs,
    bool? isLoading,
    bool? isOnline,
    Set<String>? downloadingIds,
    Map<String, double>? downloadProgress,
    Object? error = _notProvided,
  }) {
    return LibraryState(
      songs: songs ?? this.songs,
      isLoading: isLoading ?? this.isLoading,
      isOnline: isOnline ?? this.isOnline,
      downloadingIds: downloadingIds ?? this.downloadingIds,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      error: identical(error, _notProvided) ? this.error : error as String?,
    );
  }
}

class LibraryNotifier extends StateNotifier<LibraryState> {
  final SongRepository _repo;
  final DownloadService _downloads;

  LibraryNotifier(this._repo, this._downloads) : super(const LibraryState()) {
    _init();
  }

  Future<void> _init() async {
    await _repo.loadSavedUrl();
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);
    var offline = <Song>[];
    try {
      offline = await _downloads.getOfflineLibrary();
    } catch (_) {}
    final offlineIds = offline.map((song) => song.id).toSet();

    try {
      final cloudSongs = await _repo.getSongs();
      final merged = <String, Song>{};

      for (final song in cloudSongs) {
        merged[song.id] = song.copyWith(
          isOffline: offlineIds.contains(song.id),
        );
      }

      for (final song in offline) {
        merged.putIfAbsent(song.id, () => song.copyWith(isOffline: true));
      }

      state = state.copyWith(
        songs: merged.values.toList(),
        isLoading: false,
        isOnline: true,
      );
    } catch (e) {
      state = state.copyWith(
        songs: offline,
        isLoading: false,
        isOnline: false,
        error: e.toString(),
      );
    }
  }

  Future<Song?> uploadAndProcess(int stemCount) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withReadStream: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final picked = result.files.single;
    final multipart = await _toMultipartFile(picked);
    if (multipart == null) {
      state = state.copyWith(
        isLoading: false,
        error: 'Unable to read the selected audio file.',
      );
      return null;
    }
    state = state.copyWith(isLoading: true);

    try {
      final song = await _repo.processAudio(multipart, stemCount);
      await refresh();
      return song;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  Future<MultipartFile?> _toMultipartFile(PlatformFile picked) async {
    if (picked.readStream != null) {
      return MultipartFile.fromStream(
        () => picked.readStream!,
        picked.size,
        filename: picked.name,
      );
    }

    if (picked.bytes != null) {
      return MultipartFile.fromBytes(picked.bytes!, filename: picked.name);
    }

    if (picked.path != null && picked.path!.isNotEmpty) {
      return MultipartFile.fromFile(picked.path!, filename: picked.name);
    }

    return null;
  }

  Future<void> deleteSong(String songId) async {
    final cached = await _downloads.isSongCached(songId);

    try {
      if (state.isOnline) {
        await _repo.deleteSong(songId);
      }
    } catch (e) {
      if (!cached) {
        state = state.copyWith(error: e.toString());
        return;
      }
    }

    await _downloads.deleteSong(songId);
    state = state.copyWith(
      songs: state.songs.where((s) => s.id != songId).toList(),
    );
  }

  Future<void> downloadSong(Song song) async {
    _setDownloadProgress(song.id, 0);

    try {
      await _downloads.downloadSong(
        song,
        onProgress: (progress) => _setDownloadProgress(song.id, progress),
      );
      await refresh();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    } finally {
      final ids = Set<String>.from(state.downloadingIds)..remove(song.id);
      final progress = Map<String, double>.from(state.downloadProgress)
        ..remove(song.id);
      state = state.copyWith(downloadingIds: ids, downloadProgress: progress);
    }
  }

  Future<Song> resolvePlayableSong(Song song) async {
    if (await _downloads.isSongCached(song.id)) {
      return _downloads.loadLocalSong(song.id);
    }
    return song;
  }

  Future<void> updateApiUrl(String url) async {
    await _repo.updateBaseUrl(url);
    await refresh();
  }

  String get currentApiUrl => _repo.baseUrl;

  void _setDownloadProgress(String songId, double value) {
    final ids = Set<String>.from(state.downloadingIds)..add(songId);
    final progress = Map<String, double>.from(state.downloadProgress)
      ..[songId] = value;
    state = state.copyWith(downloadingIds: ids, downloadProgress: progress);
  }
}

final libraryProvider = StateNotifierProvider<LibraryNotifier, LibraryState>((
  ref,
) {
  return LibraryNotifier(
    ref.watch(songRepositoryProvider),
    ref.watch(downloadServiceProvider),
  );
});

// ─── Studio State ───
class StudioState {
  final Song? song;
  final Map<String, bool> mutedStems;
  final String activeTab; // 'mixer', 'lyrics', 'chords', 'combined'
  final int pitchShift;
  final double playbackSpeed;
  final bool isMetronomeOn;
  final bool isLoading;
  final bool isShifting;
  final bool showTools;
  final String loopState; // 'off', 'a', 'active'
  final double loopStart;
  final double loopEnd;
  final int? activeLoopSection;
  final int loadedCount;
  final int totalStems;
  final bool isExporting;
  final Map<String, List<double>> waveforms;
  final String? error;

  const StudioState({
    this.song,
    this.mutedStems = const {},
    this.activeTab = 'mixer',
    this.pitchShift = 0,
    this.playbackSpeed = 1.0,
    this.isMetronomeOn = false,
    this.isLoading = false,
    this.isShifting = false,
    this.showTools = false,
    this.loopState = 'off',
    this.loopStart = 0,
    this.loopEnd = 0,
    this.activeLoopSection,
    this.loadedCount = 0,
    this.totalStems = 0,
    this.isExporting = false,
    this.waveforms = const {},
    this.error,
  });

  StudioState copyWith({
    Song? song,
    Map<String, bool>? mutedStems,
    String? activeTab,
    int? pitchShift,
    double? playbackSpeed,
    bool? isMetronomeOn,
    bool? isLoading,
    bool? isShifting,
    bool? showTools,
    String? loopState,
    double? loopStart,
    double? loopEnd,
    Object? activeLoopSection = _notProvided,
    int? loadedCount,
    int? totalStems,
    bool? isExporting,
    Map<String, List<double>>? waveforms,
    Object? error = _notProvided,
  }) {
    return StudioState(
      song: song ?? this.song,
      mutedStems: mutedStems ?? this.mutedStems,
      activeTab: activeTab ?? this.activeTab,
      pitchShift: pitchShift ?? this.pitchShift,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      isMetronomeOn: isMetronomeOn ?? this.isMetronomeOn,
      isLoading: isLoading ?? this.isLoading,
      isShifting: isShifting ?? this.isShifting,
      showTools: showTools ?? this.showTools,
      loopState: loopState ?? this.loopState,
      loopStart: loopStart ?? this.loopStart,
      loopEnd: loopEnd ?? this.loopEnd,
      activeLoopSection: identical(activeLoopSection, _notProvided)
          ? this.activeLoopSection
          : activeLoopSection as int?,
      loadedCount: loadedCount ?? this.loadedCount,
      totalStems: totalStems ?? this.totalStems,
      isExporting: isExporting ?? this.isExporting,
      waveforms: waveforms ?? this.waveforms,
      error: identical(error, _notProvided) ? this.error : error as String?,
    );
  }
}

class StudioNotifier extends StateNotifier<StudioState> {
  final StemMixerService _mixer;
  final SongRepository _repo;
  final DownloadService _downloads;

  StudioNotifier(this._mixer, this._repo, this._downloads)
    : super(const StudioState());

  Future<void> loadSong(Song song) async {
    state = state.copyWith(
      song: song,
      isLoading: true,
      mutedStems: {},
      pitchShift: 0,
      playbackSpeed: 1.0,
      isMetronomeOn: false,
      activeTab: 'mixer',
      loopState: 'off',
      totalStems: song.stems.length,
      loadedCount: 0,
      waveforms: {},
      error: null,
    );

    try {
      _mixer.setSpeed(1.0);
      _mixer.setMetronome(active: false, bpm: song.bpm);
      await _mixer.loadStems(
        song.stems,
        onProgress: (loaded, total) {
          state = state.copyWith(loadedCount: loaded, totalStems: total);
        },
      );
      await _loadWaveforms(song, 0);

      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void toggleMute(String stemName) {
    final isMuted = state.mutedStems[stemName] ?? false;
    final newMuted = Map<String, bool>.from(state.mutedStems);
    newMuted[stemName] = !isMuted;
    state = state.copyWith(mutedStems: newMuted);
    // Delegate to mixer which preserves the pre-mute volume level.
    _mixer.toggleMute(stemName);
  }

  void solo(String stemName) {
    _mixer.solo(stemName);
    final song = state.song;
    if (song == null) return;

    final isSoloed = song.stems.keys.every(
      (k) => k == stemName
          ? !(state.mutedStems[k] ?? false)
          : (state.mutedStems[k] ?? false),
    );

    final newMuted = <String, bool>{};
    for (final k in song.stems.keys) {
      newMuted[k] = isSoloed ? false : (k != stemName);
    }
    state = state.copyWith(mutedStems: newMuted);
  }

  void setStemVolume(String stemName, double volume) {
    _mixer.setVolume(stemName, volume);
    final newMuted = Map<String, bool>.from(state.mutedStems);
    newMuted[stemName] = volume <= 0.01;
    state = state.copyWith(mutedStems: newMuted);
  }

  void setActiveTab(String tab) {
    state = state.copyWith(activeTab: tab);
  }

  void toggleTab(String tab) {
    if (state.activeTab == tab) {
      state = state.copyWith(activeTab: 'mixer');
    } else if ((state.activeTab == 'lyrics' && tab == 'chords') ||
        (state.activeTab == 'chords' && tab == 'lyrics')) {
      state = state.copyWith(activeTab: 'combined');
    } else if (state.activeTab == 'combined') {
      state = state.copyWith(activeTab: tab);
    } else {
      state = state.copyWith(activeTab: tab);
    }
  }

  void toggleTools() {
    state = state.copyWith(showTools: !state.showTools);
  }

  void setSpeed(double speed) {
    _mixer.setSpeed(speed);
    state = state.copyWith(playbackSpeed: speed);
  }

  Future<void> changePitch(int semitones) async {
    final song = state.song;
    if (song == null) return;
    if (song.isOffline) {
      state = state.copyWith(
        error: 'Pitch shift needs a server connection for cached songs.',
      );
      return;
    }

    state = state.copyWith(
      isShifting: true,
      pitchShift: semitones,
      error: null,
    );
    await _mixer.pause();

    try {
      final newStems = await _repo.shiftPitch(song.id, semitones);
      await _mixer.loadStems(newStems);
      final shiftedSong = song.copyWith(stems: newStems);
      state = state.copyWith(song: shiftedSong, waveforms: {});
      await _loadWaveforms(shiftedSong, semitones);
      state = state.copyWith(isShifting: false);
    } catch (e) {
      state = state.copyWith(
        pitchShift: 0,
        isShifting: false,
        error: e.toString(),
      );
    }
  }

  void toggleMetronome() {
    final next = !state.isMetronomeOn;
    _mixer.setMetronome(active: next, bpm: state.song?.bpm ?? 120);
    state = state.copyWith(isMetronomeOn: next);
  }

  void handleLoopToggle() {
    if (state.loopState == 'off') {
      state = state.copyWith(loopState: 'a', loopStart: _mixer.currentTime);
    } else if (state.loopState == 'a') {
      final end = _mixer.currentTime;
      final start = end < state.loopStart ? end : state.loopStart;
      final actualEnd = end < state.loopStart ? state.loopStart : end;
      _mixer.setLoop(start, actualEnd, true);
      state = state.copyWith(
        loopState: 'active',
        loopStart: start,
        loopEnd: actualEnd,
      );
    } else {
      _mixer.setLoop(0, 0, false);
      state = state.copyWith(
        loopState: 'off',
        loopStart: 0,
        loopEnd: 0,
        activeLoopSection: null,
      );
    }
  }

  void handleSectionLoop(double start, double end, int index) {
    if (state.activeLoopSection == index) {
      _mixer.setLoop(0, 0, false);
      state = state.copyWith(loopState: 'off', activeLoopSection: null);
    } else {
      _mixer.setLoop(start, end, true);
      _mixer.seek(start);
      state = state.copyWith(
        loopState: 'active',
        loopStart: start,
        loopEnd: end,
        activeLoopSection: index,
      );
    }
  }

  Future<void> updateLyric(int index, String newText) async {
    final song = state.song;
    if (song == null) return;
    final updated = List<LyricWord>.from(song.lyrics);
    updated[index] = updated[index].copyWith(text: newText);
    state = state.copyWith(song: song.copyWith(lyrics: updated));
    try {
      if (!song.isOffline) {
        await _repo.updateSong(song.id, lyrics: updated);
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    } finally {
      await _downloads.saveSongData(state.song!);
    }
  }

  Future<void> updateChord(double time, String newChord) async {
    final song = state.song;
    if (song == null) return;
    final updated = List<Chord>.from(song.chords);
    final existing = updated.indexWhere((c) => (c.time - time).abs() < 0.1);
    if (existing >= 0) {
      updated[existing] = Chord(time: time, chord: newChord);
    } else {
      updated.add(Chord(time: time, chord: newChord));
      updated.sort((a, b) => a.time.compareTo(b.time));
    }
    state = state.copyWith(song: song.copyWith(chords: updated));
    try {
      if (!song.isOffline) {
        await _repo.updateSong(song.id, chords: updated);
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    } finally {
      await _downloads.saveSongData(state.song!);
    }
  }

  Future<File?> exportMix(List<String> selectedStems) async {
    final song = state.song;
    if (song == null || selectedStems.isEmpty) return null;
    if (song.isOffline) {
      state = state.copyWith(
        error: 'Merged export needs a server connection for cached songs.',
      );
      return null;
    }

    state = state.copyWith(isExporting: true, error: null);
    try {
      return await _repo.exportMix(
        songId: song.id,
        songTitle: song.title,
        stems: selectedStems,
        semitones: state.pitchShift,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    } finally {
      state = state.copyWith(isExporting: false);
    }
  }

  Future<void> _loadWaveforms(Song song, int semitones) async {
    if (song.isOffline) return;

    for (final stem in song.stems.keys) {
      try {
        final waveform = await _repo.getWaveform(
          songId: song.id,
          stem: stem,
          semitones: semitones,
        );
        if (state.song?.id != song.id) return;
        state = state.copyWith(waveforms: {...state.waveforms, stem: waveform});
      } catch (_) {}
    }
  }
}

final studioProvider = StateNotifierProvider<StudioNotifier, StudioState>((
  ref,
) {
  return StudioNotifier(
    ref.watch(stemMixerProvider),
    ref.watch(songRepositoryProvider),
    ref.watch(downloadServiceProvider),
  );
});
