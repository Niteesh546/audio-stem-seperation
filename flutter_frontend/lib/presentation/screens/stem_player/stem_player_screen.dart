import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/song.dart';
import '../../providers/providers.dart';

class StemPlayerScreen extends ConsumerWidget {
  final Song song;

  const StemPlayerScreen({super.key, required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mixer = ref.watch(stemMixerProvider);
    final mixerState = ref.watch(mixerStateProvider).valueOrNull;
    final isPlaying = mixerState?.isPlaying ?? false;
    final volumes = mixerState?.volumes ?? const <String, double>{};
    final map = _directionMap(song.stems.keys.toList());
    final extraStems = song.stems.keys
        .where((stem) => !map.values.whereType<String>().contains(stem))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.9,
                    colors: [
                      AppColors.accent.withValues(alpha: 0.18),
                      AppColors.background,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 16,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Iconsax.close_circle),
                color: AppColors.textSecondary,
              ),
            ),
            Column(
              children: [
                const SizedBox(height: 30),
                Text(
                  'STEM PLAYER',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    color: AppColors.textPrimary.withValues(alpha: 0.34),
                  ),
                ),
                const Spacer(),
                Center(
                      child: SizedBox(
                        width: 360,
                        height: 360,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            _Arm(
                              direction: _ArmDirection.top,
                              stemName: map['top'],
                              volume: _volumeFor(map['top'], volumes),
                            ),
                            _Arm(
                              direction: _ArmDirection.bottom,
                              stemName: map['bottom'],
                              volume: _volumeFor(map['bottom'], volumes),
                            ),
                            _Arm(
                              direction: _ArmDirection.left,
                              stemName: map['left'],
                              volume: _volumeFor(map['left'], volumes),
                            ),
                            _Arm(
                              direction: _ArmDirection.right,
                              stemName: map['right'],
                              volume: _volumeFor(map['right'], volumes),
                            ),
                            _CenterOrb(
                              isPlaying: isPlaying,
                              onTap: () {
                                triggerHaptic();
                                isPlaying ? mixer.pause() : mixer.play();
                              },
                            ),
                          ],
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 220.ms)
                    .scale(
                      begin: const Offset(0.96, 0.96),
                      end: const Offset(1, 1),
                    ),
                if (extraStems.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: extraStems
                          .map(
                            (stem) => _ExtraStemSlider(
                              stemName: stem,
                              volume: _volumeFor(stem, volumes),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  'TOUCH TO MIX',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Map<String, String?> _directionMap(List<String> stems) {
    String? firstWhere(bool Function(String) test) {
      for (final stem in stems) {
        if (test(stem)) return stem;
      }
      return null;
    }

    String? firstAvailable(Iterable<String> values) {
      for (final value in values) {
        return value;
      }
      return null;
    }

    final vocals =
        firstWhere((stem) => stem == 'vocals') ?? firstAvailable(stems);
    final bass =
        firstWhere((stem) => stem == 'bass') ??
        firstAvailable(stems.where((stem) => stem != vocals));
    final drums =
        firstWhere((stem) => stem == 'drums') ??
        firstAvailable(stems.where((stem) => stem != vocals && stem != bass));
    final other =
        firstWhere((stem) => stem != vocals && stem != bass && stem != drums) ??
        firstWhere((stem) => stem == 'other');

    return {'top': vocals, 'bottom': bass, 'left': drums, 'right': other};
  }

  double _volumeFor(String? stemName, Map<String, double> volumes) {
    if (stemName == null) return 0;
    return volumes[stemName] ?? 1;
  }
}

enum _ArmDirection { top, bottom, left, right }

class _Arm extends ConsumerWidget {
  final _ArmDirection direction;
  final String? stemName;
  final double volume;

  const _Arm({
    required this.direction,
    required this.stemName,
    required this.volume,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (stemName == null) return const SizedBox.shrink();

    final color = AppColors.stemColor(stemName!);
    final isVertical =
        direction == _ArmDirection.top || direction == _ArmDirection.bottom;
    final size = isVertical ? const Size(86, 146) : const Size(146, 86);
    final alignment = switch (direction) {
      _ArmDirection.top => Alignment.topCenter,
      _ArmDirection.bottom => Alignment.bottomCenter,
      _ArmDirection.left => Alignment.centerLeft,
      _ArmDirection.right => Alignment.centerRight,
    };
    final borderRadius = switch (direction) {
      _ArmDirection.top => const BorderRadius.vertical(
        top: Radius.circular(48),
      ),
      _ArmDirection.bottom => const BorderRadius.vertical(
        bottom: Radius.circular(48),
      ),
      _ArmDirection.left => const BorderRadius.horizontal(
        left: Radius.circular(48),
      ),
      _ArmDirection.right => const BorderRadius.horizontal(
        right: Radius.circular(48),
      ),
    };

    return Align(
      alignment: alignment,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: (details) => _setVolume(ref, details.localPosition, size),
        onPanUpdate: (details) => _setVolume(ref, details.localPosition, size),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: borderRadius,
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Stack(
              children: [
                _VolumeFill(direction: direction, color: color, volume: volume),
                Center(
                  child: RotatedBox(
                    quarterTurns: switch (direction) {
                      _ArmDirection.left => 3,
                      _ArmDirection.right => 1,
                      _ => 0,
                    },
                    child: Text(
                      stemName!.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: AppColors.textPrimary.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _setVolume(WidgetRef ref, Offset position, Size size) {
    final raw = switch (direction) {
      _ArmDirection.top => 1 - (position.dy / size.height),
      _ArmDirection.bottom => position.dy / size.height,
      _ArmDirection.left => 1 - (position.dx / size.width),
      _ArmDirection.right => position.dx / size.width,
    };
    final volume = raw.clamp(0.0, 1.0).toDouble();
    ref.read(studioProvider.notifier).setStemVolume(stemName!, volume);
    if (volume == 0 || volume == 1) triggerHaptic();
  }
}

class _VolumeFill extends StatelessWidget {
  final _ArmDirection direction;
  final Color color;
  final double volume;

  const _VolumeFill({
    required this.direction,
    required this.color,
    required this.volume,
  });

  @override
  Widget build(BuildContext context) {
    final alignment = switch (direction) {
      _ArmDirection.top => Alignment.bottomCenter,
      _ArmDirection.bottom => Alignment.topCenter,
      _ArmDirection.left => Alignment.centerRight,
      _ArmDirection.right => Alignment.centerLeft,
    };

    return Align(
      alignment: alignment,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        width:
            direction == _ArmDirection.top || direction == _ArmDirection.bottom
            ? double.infinity
            : 146 * volume,
        height:
            direction == _ArmDirection.top || direction == _ArmDirection.bottom
            ? 146 * volume
            : double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.2),
              color.withValues(alpha: 0.72),
            ],
          ),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.36), blurRadius: 24),
          ],
        ),
      ),
    );
  }
}

class _CenterOrb extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;

  const _CenterOrb({required this.isPlaying, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
          onTap: onTap,
          child: Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.background.withValues(alpha: 0.88),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withValues(
                    alpha: isPlaying ? 0.4 : 0.16,
                  ),
                  blurRadius: isPlaying ? 34 : 18,
                ),
              ],
            ),
            child: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: AppColors.textPrimary,
              size: 38,
            ),
          ),
        )
        .animate(target: isPlaying ? 1 : 0)
        .scale(
          begin: const Offset(1, 1),
          end: const Offset(1.08, 1.08),
          duration: 700.ms,
          curve: Curves.easeInOut,
        )
        .then()
        .scale(
          begin: const Offset(1.08, 1.08),
          end: const Offset(1, 1),
          duration: 700.ms,
          curve: Curves.easeInOut,
        );
  }
}

class _ExtraStemSlider extends ConsumerWidget {
  final String stemName;
  final double volume;

  const _ExtraStemSlider({required this.stemName, required this.volume});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = AppColors.stemColor(stemName);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              stemName.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: color,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                thumbColor: color,
                activeTrackColor: color,
                inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
              ),
              child: Slider(
                value: volume.clamp(0.0, 1.0).toDouble(),
                onChanged: (value) => ref
                    .read(studioProvider.notifier)
                    .setStemVolume(stemName, value),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
