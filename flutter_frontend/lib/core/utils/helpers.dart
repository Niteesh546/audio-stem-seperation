import 'package:flutter/services.dart';

/// Format seconds into m:ss
String formatTime(double seconds) {
  final min = (seconds / 60).floor();
  final sec = (seconds % 60).floor();
  return '$min:${sec.toString().padLeft(2, '0')}';
}

/// Transpose a key by semitones
String transposeKey(String? originalKey, int semitones) {
  if (originalKey == null || originalKey.isEmpty) return '';
  const notes = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];
  final parts = originalKey.split(' ');
  final root = parts[0];
  final suffix = parts.length > 1 ? parts.sublist(1).join(' ') : '';
  final index = notes.indexOf(root);
  if (index == -1) return originalKey;
  var newIndex = (index + semitones) % 12;
  if (newIndex < 0) newIndex += 12;
  return '${notes[newIndex]} $suffix'.trim();
}

/// Trigger a light haptic feedback
Future<void> triggerHaptic() async {
  await HapticFeedback.lightImpact();
}
