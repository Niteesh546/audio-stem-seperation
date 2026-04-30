import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/song.dart';

class ChordGrid extends StatefulWidget {
  final List<Chord> chords;
  final List<LyricWord> lyrics;
  final double bpm;
  final double duration;
  final double currentTime;
  final int timeSignature;
  final bool showLyrics;
  final void Function(double) onSeek;
  final void Function(double time, String chord) onEditChord;

  const ChordGrid({
    super.key,
    required this.chords,
    required this.lyrics,
    required this.bpm,
    required this.duration,
    required this.currentTime,
    required this.timeSignature,
    required this.showLyrics,
    required this.onSeek,
    required this.onEditChord,
  });

  @override
  State<ChordGrid> createState() => _ChordGridState();
}

class _ChordGridState extends State<ChordGrid> {
  final _scrollController = ScrollController();
  int _lastActive = -1;

  List<_Measure> get _measures {
    if (widget.bpm <= 0 || widget.duration <= 0) return [];
    final beatsPerMeasure = widget.timeSignature;
    final secPerBeat = 60.0 / widget.bpm;
    final secPerMeasure = secPerBeat * beatsPerMeasure;
    final total = (widget.duration / secPerMeasure).ceil();
    final measures = <_Measure>[];
    String? prevChord;

    for (int m = 0; m < total; m++) {
      final start = m * secPerMeasure;
      final end = start + secPerMeasure;
      final beats = <_Beat>[];

      for (int b = 0; b < beatsPerMeasure; b++) {
        final beatTime = start + (b * secPerBeat);
        Chord? closest;
        double minDist = double.infinity;
        for (final c in widget.chords) {
          final d = (c.time - beatTime).abs();
          if (d < minDist) {
            minDist = d;
            closest = c;
          }
        }
        String? display;
        String? actual;
        if (closest != null && minDist < secPerBeat) {
          actual = closest.chord;
          if (actual != prevChord) {
            display = actual;
            prevChord = actual;
          }
        }
        beats.add(_Beat(display: display, actual: actual, time: beatTime));
      }

      final mLyrics = widget.showLyrics
          ? widget.lyrics
                .where((w) => w.start >= start && w.start < end)
                .toList()
          : <LyricWord>[];

      measures.add(
        _Measure(
          index: m,
          start: start,
          end: end,
          beats: beats,
          lyrics: mLyrics,
        ),
      );
    }
    return measures;
  }

  int get _activeIndex => _measures.indexWhere(
    (m) => widget.currentTime >= m.start && widget.currentTime < m.end,
  );

  @override
  void didUpdateWidget(covariant ChordGrid old) {
    super.didUpdateWidget(old);
    final idx = _activeIndex;
    if (idx != -1 && idx != _lastActive) {
      _lastActive = idx;
      final offset = (idx * 100.0) - 150;
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          offset.clamp(0, _scrollController.position.maxScrollExtent),
          duration: 300.ms,
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final measures = _measures;
    final activeIdx = _activeIndex;

    return SizedBox(
      height: 400,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        itemCount: measures.length,
        itemBuilder: (context, idx) {
          final m = measures[idx];
          final isActive = idx == activeIdx;
          final activeBeat = isActive
              ? ((widget.currentTime - m.start) /
                        ((m.end - m.start) / m.beats.length))
                    .floor()
              : -1;

          return GestureDetector(
            onTap: () => widget.onSeek(m.start),
            child: AnimatedContainer(
              duration: 250.ms,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isActive
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isActive
                      ? AppColors.accent.withValues(alpha: 0.4)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          '${m.index + 1}',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textDisabled,
                          ),
                        ),
                      ),
                      ...m.beats.asMap().entries.map((e) {
                        final i = e.key;
                        final beat = e.value;
                        final isBeatActive = isActive && activeBeat == i;

                        return Expanded(
                          child: GestureDetector(
                            onTap: () => widget.onSeek(beat.time),
                            onLongPress: () => widget.onEditChord(
                              beat.time,
                              beat.actual ?? beat.display ?? 'N.C.',
                            ),
                            child: AnimatedContainer(
                              duration: 150.ms,
                              height: 52,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: isBeatActive
                                    ? AppColors.accent
                                    : Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isBeatActive
                                      ? Colors.white.withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.04),
                                ),
                                boxShadow: isBeatActive
                                    ? [
                                        BoxShadow(
                                          color: AppColors.accent.withValues(
                                            alpha: 0.4,
                                          ),
                                          blurRadius: 16,
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Center(
                                child: beat.display != null
                                    ? Text(
                                        beat.display!,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: isBeatActive
                                              ? Colors.white
                                              : AppColors.textPrimary,
                                        ),
                                      )
                                    : Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white.withValues(
                                            alpha: 0.1,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  if (widget.showLyrics && m.lyrics.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 24),
                      child: Text.rich(
                        TextSpan(
                          children: m.lyrics.map((w) {
                            final isWordActive = widget.currentTime >= w.start;
                            return TextSpan(
                              text: '${w.text} ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isWordActive
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: isWordActive
                                    ? AppColors.textPrimary
                                    : AppColors.textDisabled,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Measure {
  final int index;
  final double start, end;
  final List<_Beat> beats;
  final List<LyricWord> lyrics;
  _Measure({
    required this.index,
    required this.start,
    required this.end,
    required this.beats,
    required this.lyrics,
  });
}

class _Beat {
  final String? display, actual;
  final double time;
  _Beat({this.display, this.actual, required this.time});
}
