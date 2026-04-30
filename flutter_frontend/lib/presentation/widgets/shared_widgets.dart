import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// A frosted glass card with warm ember styling
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? borderColor;
  final double blurAmount;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 24,
    this.borderColor,
    this.blurAmount = 20,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurAmount, sigmaY: blurAmount),
        child: Container(
          padding: padding ?? const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Custom modal dialog with Warm Ember styling
class AppModal extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? content;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDanger;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  const AppModal({
    super.key,
    required this.title,
    this.message,
    this.content,
    this.confirmLabel = 'Save',
    this.cancelLabel = 'Cancel',
    this.isDanger = false,
    this.onConfirm,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                if (message != null) ...[
                  const SizedBox(height: 8),
                  Text(message!, style: Theme.of(context).textTheme.bodyMedium),
                ],
                if (content != null) ...[const SizedBox(height: 20), content!],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: onCancel ?? () => Navigator.pop(context),
                        child: Text(
                          cancelLabel,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onConfirm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDanger
                              ? AppColors.error
                              : AppColors.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          isDanger ? 'Delete' : confirmLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Input modal for editing text
Future<String?> showInputModal(
  BuildContext context, {
  required String title,
  String? message,
  String initialValue = '',
}) {
  final controller = TextEditingController(text: initialValue);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AppModal(
      title: title,
      message: message,
      content: TextField(
        controller: controller,
        autofocus: true,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: const InputDecoration(hintText: 'Enter value...'),
      ),
      onConfirm: () => Navigator.pop(ctx, controller.text),
      onCancel: () => Navigator.pop(ctx, null),
    ),
  );
}

/// Confirm delete modal
Future<bool> showDeleteModal(BuildContext context, {String? message}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AppModal(
      title: 'Delete Song?',
      message: message ?? 'This action cannot be undone.',
      isDanger: true,
      onConfirm: () => Navigator.pop(ctx, true),
      onCancel: () => Navigator.pop(ctx, false),
    ),
  );
  return result ?? false;
}

class EmberParticles extends StatefulWidget {
  final int count;

  const EmberParticles({super.key, this.count = 26});

  @override
  State<EmberParticles> createState() => _EmberParticlesState();
}

class _EmberParticlesState extends State<EmberParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _EmberParticlePainter(
              progress: _controller.value,
              count: widget.count,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _EmberParticlePainter extends CustomPainter {
  final double progress;
  final int count;

  _EmberParticlePainter({required this.progress, required this.count});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < count; i++) {
      final seed = i * 37.17;
      final phase = (progress + (i / count)) % 1.0;
      final x = (math.sin(seed) * 0.5 + 0.5) * size.width;
      final drift = math.sin((phase * math.pi * 2) + seed) * 18;
      final y = size.height - (phase * size.height * 0.85);
      final radius = 1.2 + (math.sin(seed * 1.7).abs() * 2.2);
      final alpha = (math.sin(phase * math.pi) * 0.22).clamp(0.0, 0.22);

      paint.color = AppColors.accent.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x + drift, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EmberParticlePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.count != count;
  }
}
