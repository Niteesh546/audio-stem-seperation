import 'dart:math' as math;

import 'package:flutter/material.dart';

class WaveformPainter extends CustomPainter {
  final Color color;
  final double progress;
  final int seed;
  final List<double>? samples;

  const WaveformPainter({
    required this.color,
    required this.progress,
    required this.seed,
    this.samples,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final basePaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final activePaint = Paint()
      ..color = color.withValues(alpha: 0.82)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;
    final bars = (size.width / 5).floor().clamp(24, 120);
    final activeX = size.width * progress.clamp(0.0, 1.0);
    final random = math.Random(seed);
    final phases = List<double>.generate(
      4,
      (_) => random.nextDouble() * math.pi,
    );

    for (var i = 0; i < bars; i++) {
      final t = i / (bars - 1);
      final x = t * size.width;
      final sampleValue = _sampleAt(t);
      final height = sampleValue != null
          ? (size.height * (0.12 + sampleValue * 0.76)).clamp(
              4.0,
              size.height * 0.86,
            )
          : _fallbackHeight(t, size.height, random, phases);
      final paint = x <= activeX ? activePaint : basePaint;

      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint,
      );
    }
  }

  double? _sampleAt(double t) {
    final data = samples;
    if (data == null || data.isEmpty) return null;
    final index = (t * (data.length - 1)).round().clamp(0, data.length - 1);
    return data[index].clamp(0.0, 1.0).toDouble();
  }

  double _fallbackHeight(
    double t,
    double maxHeight,
    math.Random random,
    List<double> phases,
  ) {
    final wave =
        (math.sin(t * math.pi * 8 + phases[0]) * 0.35) +
        (math.sin(t * math.pi * 19 + phases[1]) * 0.22) +
        (math.sin(t * math.pi * 31 + phases[2]) * 0.16);
    final envelope = math.sin(t * math.pi).clamp(0.25, 1.0);
    final jitter = 0.72 + random.nextDouble() * 0.34;
    return (maxHeight * (0.18 + wave.abs() * 0.64) * envelope * jitter).clamp(
      4.0,
      maxHeight * 0.82,
    );
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.progress != progress ||
        oldDelegate.seed != seed ||
        oldDelegate.samples != samples;
  }
}
