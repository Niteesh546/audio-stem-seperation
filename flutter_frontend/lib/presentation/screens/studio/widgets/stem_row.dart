import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../../../core/theme/app_colors.dart';
import 'waveform_painter.dart';

class StemRow extends StatelessWidget {
  final String name;
  final bool isMuted;
  final double progress;
  final List<double>? waveform;
  final VoidCallback onToggleMute;
  final VoidCallback onSolo;

  const StemRow({
    super.key,
    required this.name,
    required this.isMuted,
    required this.progress,
    this.waveform,
    required this.onToggleMute,
    required this.onSolo,
  });

  IconData _icon() {
    switch (name) {
      case 'vocals':
        return Iconsax.microphone;
      case 'drums':
        return Iconsax.music_circle;
      case 'bass':
        return Iconsax.music;
      case 'piano':
        return Iconsax.keyboard;
      case 'guitar':
        return Iconsax.musicnote;
      default:
        return Iconsax.layer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.stemColor(name);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onLongPress: onSolo,
          child: Container(
            height: 76,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Stack(
              children: [
                // Progress fill — uses LayoutBuilder to match actual row width
                LayoutBuilder(
                  builder: (context, constraints) {
                    return AnimatedContainer(
                      duration: 100.ms,
                      width: constraints.maxWidth * progress,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [
                            color.withValues(alpha: 0.15),
                            color.withValues(alpha: 0.03),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 76, right: 70),
                    child: CustomPaint(
                      painter: WaveformPainter(
                        color: color,
                        progress: progress,
                        seed: name.hashCode,
                        samples: waveform,
                      ),
                    ),
                  ),
                ),
                // Content
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      // Icon
                      AnimatedOpacity(
                        duration: 200.ms,
                        opacity: isMuted ? 0.4 : 1.0,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(_icon(), size: 20, color: color),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Name
                      Expanded(
                        child: AnimatedDefaultTextStyle(
                          duration: 200.ms,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isMuted
                                ? AppColors.textDisabled
                                : AppColors.textPrimary,
                            letterSpacing: 0.5,
                          ),
                          child: Text(
                            name[0].toUpperCase() + name.substring(1),
                          ),
                        ),
                      ),
                      // Mute button
                      GestureDetector(
                        onTap: onToggleMute,
                        child: AnimatedContainer(
                          duration: 200.ms,
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isMuted
                                ? Colors.white.withValues(alpha: 0.05)
                                : color.withValues(alpha: 0.2),
                            boxShadow: isMuted
                                ? []
                                : [
                                    BoxShadow(
                                      color: color.withValues(alpha: 0.3),
                                      blurRadius: 12,
                                    ),
                                  ],
                          ),
                          child: Icon(
                            isMuted
                                ? Iconsax.volume_cross
                                : Iconsax.volume_high,
                            size: 18,
                            color: isMuted ? AppColors.textDisabled : color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
