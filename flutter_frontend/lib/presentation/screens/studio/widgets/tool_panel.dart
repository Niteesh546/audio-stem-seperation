import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/helpers.dart';
import '../../../providers/providers.dart';

class ToolPanel extends ConsumerWidget {
  final StudioState studio;
  const ToolPanel({super.key, required this.studio});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(studioProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.95),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: Column(
        children: [
          // Speed
          _ToolRow(
            icon: Iconsax.speedometer,
            label: 'Speed',
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [0.75, 1.0, 1.25, 1.5].map((s) {
                  final active = studio.playbackSpeed == s;
                  return GestureDetector(
                    onTap: () {
                      triggerHaptic();
                      notifier.setSpeed(s);
                    },
                    child: AnimatedContainer(
                      duration: 150.ms,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: active ? AppColors.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.4,
                                  ),
                                  blurRadius: 8,
                                ),
                              ]
                            : [],
                      ),
                      child: Text(
                        '${s}x',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : AppColors.textDisabled,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Pitch
          _ToolRow(
            icon: Iconsax.arrow_swap_horizontal,
            label: 'Pitch',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                transposeKey(studio.song?.key, studio.pitchShift),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PitchBtn(
                    label: '-',
                    onTap: () => notifier.changePitch(studio.pitchShift - 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${studio.pitchShift}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  _PitchBtn(
                    label: '+',
                    onTap: () => notifier.changePitch(studio.pitchShift + 1),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Metronome
          _ToolRow(
            icon: Iconsax.timer_1,
            label: 'Metronome',
            child: GestureDetector(
              onTap: () {
                triggerHaptic();
                notifier.toggleMetronome();
              },
              child: AnimatedContainer(
                duration: 200.ms,
                width: 48,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: studio.isMetronomeOn
                      ? AppColors.textPrimary
                      : AppColors.elevated,
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: studio.isMetronomeOn ? 0 : 0.1,
                    ),
                  ),
                ),
                child: AnimatedAlign(
                  duration: 200.ms,
                  alignment: studio.isMetronomeOn
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: studio.isMetronomeOn
                          ? AppColors.background
                          : AppColors.textDisabled,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.05, end: 0);
  }
}

class _ToolRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;
  final Widget? trailing;
  const _ToolRow({
    required this.icon,
    required this.label,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        const Spacer(),
        child,
      ],
    );
  }
}

class _PitchBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PitchBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        triggerHaptic();
        onTap();
      },
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.elevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
