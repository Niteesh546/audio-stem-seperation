import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/helpers.dart';
import '../../../../data/models/song.dart';
// stem_mixer_service accessed via provider
import '../../../providers/providers.dart';
import '../../stem_player/stem_player_screen.dart';

class PlaybackControls extends ConsumerWidget {
  final Song song;
  final StudioState studio;

  const PlaybackControls({super.key, required this.song, required this.studio});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mixer = ref.watch(stemMixerProvider);
    final mixerState = ref.watch(mixerStateProvider);
    final currentTime =
        mixerState.whenOrNull(data: (s) => s.currentTime) ?? 0.0;
    final isPlaying = mixerState.whenOrNull(data: (s) => s.isPlaying) ?? false;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: bottomPad + 16,
          ),
          decoration: BoxDecoration(
            color: AppColors.background.withValues(alpha: 0.92),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 30,
                offset: const Offset(0, -10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Seek bar
              _SeekBar(
                currentTime: currentTime,
                duration: song.duration,
                loopState: studio.loopState,
                loopStart: studio.loopStart,
                loopEnd: studio.loopEnd,
                onSeek: (t) => mixer.seek(t),
              ),
              const SizedBox(height: 16),
              // Transport controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Lyrics tab
                  _TabBtn(
                    icon: Iconsax.text,
                    active:
                        studio.activeTab == 'lyrics' ||
                        studio.activeTab == 'combined',
                    onTap: () =>
                        ref.read(studioProvider.notifier).toggleTab('lyrics'),
                  ),
                  // Skip back
                  IconButton(
                    onPressed: () =>
                        mixer.seek((currentTime - 10).clamp(0, song.duration)),
                    icon: const Icon(Iconsax.backward_10_seconds, size: 26),
                    color: AppColors.textSecondary,
                  ),
                  // Play / Pause
                  GestureDetector(
                    onTap: () {
                      triggerHaptic();
                      isPlaying ? mixer.pause() : mixer.play();
                    },
                    child: AnimatedContainer(
                      duration: 200.ms,
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.accentGradient,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.5),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  // Skip forward
                  IconButton(
                    onPressed: () =>
                        mixer.seek((currentTime + 10).clamp(0, song.duration)),
                    icon: const Icon(Iconsax.forward_10_seconds, size: 26),
                    color: AppColors.textSecondary,
                  ),
                  // Chords tab
                  _TabBtn(
                    icon: Iconsax.grid_1,
                    active:
                        studio.activeTab == 'chords' ||
                        studio.activeTab == 'combined',
                    onTap: () =>
                        ref.read(studioProvider.notifier).toggleTab('chords'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Bottom row: stem player + loop
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StemPlayerBtn(onTap: () => _openStemPlayer(context, song)),
                  _LoopBtn(
                    loopState: studio.loopState,
                    onTap: () {
                      triggerHaptic();
                      ref.read(studioProvider.notifier).handleLoopToggle();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _openStemPlayer(BuildContext context, Song song) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      pageBuilder: (_, animation, secondaryAnimation) =>
          StemPlayerScreen(song: song),
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 220),
    ),
  );
}

class _StemPlayerBtn extends StatelessWidget {
  final VoidCallback onTap;

  const _StemPlayerBtn({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        triggerHaptic();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.elevated,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.gamepad_rounded, size: 18, color: AppColors.accent),
            SizedBox(width: 8),
            Text(
              'Stem Player',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Seek bar with drag-debounce: only performs actual audio seek on drag end,
/// not continuously during slider movement. This prevents rapid-fire
/// pause/seek/play cycles that cause audible clicks and stutter.
class _SeekBar extends StatefulWidget {
  final double currentTime, duration, loopStart, loopEnd;
  final String loopState;
  final void Function(double) onSeek;

  const _SeekBar({
    required this.currentTime,
    required this.duration,
    required this.loopState,
    required this.loopStart,
    required this.loopEnd,
    required this.onSeek,
  });

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  bool _isDragging = false;
  double _dragValue = 0;

  double get _displayTime => _isDragging ? _dragValue : widget.currentTime;

  @override
  Widget build(BuildContext context) {
    final progress = widget.duration > 0
        ? (_displayTime / widget.duration).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      children: [
        Row(
          children: [
            Text(formatTime(_displayTime), style: _timeStyle),
            const Spacer(),
            Text(formatTime(widget.duration), style: _timeStyle),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 24,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final trackWidth = constraints.maxWidth;
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Loop region — uses actual track width, not magic number
                  if (widget.loopState != 'off' && widget.duration > 0)
                    Positioned(
                      left: (widget.loopStart / widget.duration) * trackWidth,
                      width:
                          ((widget.loopEnd > 0
                                      ? widget.loopEnd
                                      : widget.currentTime) -
                                  widget.loopStart) /
                              widget.duration *
                              trackWidth,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  // Track
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.elevated,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Progress
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: AppColors.accentGradient,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Slider — drag debounce: only seek on drag end
                  SliderTheme(
                    data: SliderThemeData(
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 16,
                      ),
                      thumbColor: AppColors.textPrimary,
                      overlayColor: AppColors.accent.withValues(alpha: 0.2),
                      trackHeight: 0,
                      activeTrackColor: Colors.transparent,
                      inactiveTrackColor: Colors.transparent,
                    ),
                    child: Slider(
                      value: _displayTime.clamp(
                        0,
                        widget.duration > 0 ? widget.duration : 1,
                      ),
                      max: widget.duration > 0 ? widget.duration : 1,
                      onChangeStart: (value) {
                        setState(() {
                          _isDragging = true;
                          _dragValue = value;
                        });
                      },
                      onChanged: (value) {
                        // Update visual position only — no audio seek yet
                        setState(() => _dragValue = value);
                      },
                      onChangeEnd: (value) {
                        setState(() => _isDragging = false);
                        // Perform the actual audio seek only when drag ends
                        widget.onSeek(value);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  TextStyle get _timeStyle => const TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: AppColors.textDisabled,
    fontFamily: 'monospace',
  );
}

class _TabBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _TabBtn({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        triggerHaptic();
        onTap();
      },
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? AppColors.textPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.2),
                    blurRadius: 12,
                  ),
                ]
              : [],
        ),
        child: Icon(
          icon,
          size: 22,
          color: active ? AppColors.background : AppColors.textDisabled,
        ),
      ),
    );
  }
}

class _LoopBtn extends StatelessWidget {
  final String loopState;
  final VoidCallback onTap;
  const _LoopBtn({required this.loopState, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isActive = loopState == 'active';
    final isSettingB = loopState == 'a';

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.accent
              : isSettingB
              ? AppColors.elevated
              : AppColors.elevated,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: isSettingB
                ? AppColors.success
                : isActive
                ? AppColors.accent
                : Colors.white.withValues(alpha: 0.05),
          ),
        ),
        child: isSettingB
            ? Text(
                'Set B',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              )
            : Icon(
                Iconsax.repeat,
                size: 18,
                color: isActive ? Colors.white : AppColors.textDisabled,
              ),
      ),
    );
  }
}
