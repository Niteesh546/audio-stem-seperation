import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/song.dart';

class LyricsView extends StatefulWidget {
  final List<LyricWord> lyrics;
  final double currentTime;
  final void Function(double) onSeek;
  final void Function(int index, String text) onEditLyric;

  const LyricsView({
    super.key,
    required this.lyrics,
    required this.currentTime,
    required this.onSeek,
    required this.onEditLyric,
  });

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final _scrollController = ScrollController();
  int _lastActiveIndex = -1;

  int get _activeIndex => widget.lyrics.indexWhere(
    (w) => widget.currentTime >= w.start && widget.currentTime <= w.end,
  );

  @override
  void didUpdateWidget(covariant LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final idx = _activeIndex;
    if (idx != -1 && idx != _lastActiveIndex) {
      _lastActiveIndex = idx;
      _scrollToIndex(idx);
    }
  }

  void _scrollToIndex(int index) {
    final offset = (index * 60.0) - 150;
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        offset.clamp(0, _scrollController.position.maxScrollExtent),
        duration: 300.ms,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lyrics.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Center(
          child: Text(
            'No lyrics available.',
            style: TextStyle(color: AppColors.textDisabled, fontSize: 16),
          ),
        ),
      );
    }

    return SizedBox(
      height: 400,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        itemCount: widget.lyrics.length,
        itemBuilder: (context, i) {
          final word = widget.lyrics[i];
          final isActive = i == _activeIndex;
          final isPast = widget.currentTime > word.end;

          return GestureDetector(
            onTap: () => widget.onSeek(word.start),
            onLongPress: () => widget.onEditLyric(i, word.text),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: AnimatedDefaultTextStyle(
                duration: 250.ms,
                curve: Curves.easeOut,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isActive ? 26 : 18,
                  fontWeight: isActive ? FontWeight.w900 : FontWeight.w500,
                  color: isActive
                      ? AppColors.textPrimary
                      : isPast
                      ? AppColors.textSecondary.withValues(alpha: 0.5)
                      : AppColors.textDisabled,
                  shadows: isActive
                      ? [
                          Shadow(
                            color: AppColors.accent.withValues(alpha: 0.4),
                            blurRadius: 20,
                          ),
                        ]
                      : [],
                ),
                child: Text(word.text),
              ),
            ),
          );
        },
      ),
    );
  }
}
