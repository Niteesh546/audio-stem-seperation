import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/song.dart';

class SectionPills extends StatelessWidget {
  final List<Section> sections;
  final double currentTime;
  final void Function(double) onSeek;
  final void Function(double start, double end, int index) onLoopSection;
  final int? activeLoopSection;

  const SectionPills({
    super.key,
    required this.sections,
    required this.currentTime,
    required this.onSeek,
    required this.onLoopSection,
    this.activeLoopSection,
  });

  @override
  Widget build(BuildContext context) {
    if (sections.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: sections.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final sec = sections[i];
          final isActive = currentTime >= sec.start && currentTime < sec.end;
          final isLooped = activeLoopSection == i;

          return GestureDetector(
            onTap: () => onSeek(sec.start),
            onDoubleTap: () => onLoopSection(sec.start, sec.end, i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: isActive || isLooped
                    ? AppColors.textPrimary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: isActive || isLooped
                      ? AppColors.textPrimary
                      : Colors.white.withValues(alpha: 0.1),
                ),
                boxShadow: isLooped
                    ? [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.4),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  isLooped ? '${sec.label} 🔁' : sec.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isActive || isLooped
                        ? AppColors.background
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
