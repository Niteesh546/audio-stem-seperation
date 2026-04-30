import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/song.dart';
import '../../../data/services/stem_mixer_service.dart';
import '../../providers/providers.dart';
import '../../widgets/shared_widgets.dart';
import '../stem_player/stem_player_screen.dart';
import 'widgets/stem_row.dart';
import 'widgets/lyrics_view.dart';
import 'widgets/chord_grid.dart';
import 'widgets/section_pills.dart';
import 'widgets/playback_controls.dart';
import 'widgets/tool_panel.dart';
import 'widgets/export_sheet.dart';

class StudioScreen extends ConsumerWidget {
  const StudioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studio = ref.watch(studioProvider);
    final mixer = ref.watch(stemMixerProvider);
    final song = studio.song;
    if (song == null) return const SizedBox.shrink();

    ref.listen<StudioState>(studioProvider, (previous, next) {
      if (next.error == null || next.error == previous?.error) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(next.error!)));
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: EmberParticles()),
          // Ambient glow
          Positioned(
            top: -100,
            right: -60,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accent.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Main content
          Column(
            children: [
              _StudioAppBar(song: song, studio: studio),
              // Tool panel
              AnimatedSize(
                duration: 300.ms,
                curve: Curves.easeOutCubic,
                child: studio.showTools
                    ? ToolPanel(studio: studio)
                    : const SizedBox.shrink(),
              ),
              // Content area
              Expanded(
                child: studio.isLoading
                    ? _LoadingView(studio: studio)
                    : _ContentArea(studio: studio, song: song, mixer: mixer),
              ),
            ],
          ),
          // Bottom playback controls
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: PlaybackControls(song: song, studio: studio),
          ),
        ],
      ),
    );
  }
}

class _StudioAppBar extends ConsumerWidget {
  final Song song;
  final StudioState studio;
  const _StudioAppBar({required this.song, required this.studio});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            bottom: 12,
          ),
          decoration: BoxDecoration(
            color: AppColors.background.withValues(alpha: 0.8),
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
            ),
          ),
          child: Row(
            children: [
              // Back
              _CircleBtn(
                icon: Iconsax.arrow_left,
                onTap: () {
                  ref.read(stemMixerProvider).pause();
                  Navigator.pop(context);
                },
              ),
              const Spacer(),
              // Title
              Column(
                children: [
                  Text(
                    song.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _InfoChip(
                        label: transposeKey(song.key, studio.pitchShift),
                      ),
                      const SizedBox(width: 6),
                      _InfoChip(label: '${song.bpm.round()} BPM'),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  _CircleBtn(
                    icon: studio.isExporting
                        ? Iconsax.timer_1
                        : Iconsax.document_download,
                    active: studio.isExporting,
                    onTap: () =>
                        showExportSheet(context, song: song, studio: studio),
                  ),
                  const SizedBox(width: 8),
                  _CircleBtn(
                    icon: Iconsax.setting_4,
                    active: studio.showTools,
                    onTap: () =>
                        ref.read(studioProvider.notifier).toggleTools(),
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

class _LoadingView extends StatelessWidget {
  final StudioState studio;
  const _LoadingView({required this.studio});

  @override
  Widget build(BuildContext context) {
    return Center(
      child:
          Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.accent,
                      value: studio.totalStems > 0
                          ? studio.loadedCount / studio.totalStems
                          : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    studio.isShifting
                        ? 'Shifting Pitch...'
                        : 'Loading Stems (${studio.loadedCount}/${studio.totalStems})...',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fade(begin: 0.6, end: 1.0, duration: 1000.ms),
    );
  }
}

class _ContentArea extends ConsumerWidget {
  final StudioState studio;
  final Song song;
  final StemMixerService mixer;
  const _ContentArea({
    required this.studio,
    required this.song,
    required this.mixer,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mixerState = ref.watch(mixerStateProvider);
    final currentTime = mixerState.whenOrNull(data: (s) => s.currentTime) ?? 0;

    return ListView(
      padding: const EdgeInsets.only(bottom: 240, top: 4),
      children: [
        // Section pills
        SectionPills(
          sections: song.sections,
          currentTime: currentTime,
          onSeek: (t) => mixer.seek(t),
          onLoopSection: (start, end, i) => ref
              .read(studioProvider.notifier)
              .handleSectionLoop(start, end, i),
          activeLoopSection: studio.activeLoopSection,
        ),
        const SizedBox(height: 8),
        // Tab content
        AnimatedSwitcher(
          duration: 300.ms,
          switchInCurve: Curves.easeOut,
          child: _buildTabContent(context, ref, currentTime),
        ),
      ],
    );
  }

  Widget _buildTabContent(
    BuildContext context,
    WidgetRef ref,
    double currentTime,
  ) {
    switch (studio.activeTab) {
      case 'lyrics':
        return LyricsView(
          key: const ValueKey('lyrics'),
          lyrics: song.lyrics,
          currentTime: currentTime,
          onSeek: (t) => ref.read(stemMixerProvider).seek(t),
          onEditLyric: (i, text) async {
            final updated = await showInputModal(
              context,
              title: 'Edit Lyric',
              initialValue: text,
            );
            if (updated != null && updated != text) {
              ref.read(studioProvider.notifier).updateLyric(i, updated);
            }
          },
        );
      case 'chords':
      case 'combined':
        return ChordGrid(
          key: ValueKey(studio.activeTab),
          chords: song.chords,
          lyrics: song.lyrics,
          bpm: song.bpm,
          duration: song.duration,
          currentTime: currentTime,
          timeSignature: song.timeSignature,
          showLyrics: studio.activeTab == 'combined',
          onSeek: (t) => ref.read(stemMixerProvider).seek(t),
          onEditChord: (time, chord) async {
            final updated = await showInputModal(
              context,
              title: 'Edit Chord',
              initialValue: chord,
            );
            if (updated != null && updated != chord) {
              ref.read(studioProvider.notifier).updateChord(time, updated);
            }
          },
        );
      default:
        return Column(
          key: const ValueKey('mixer'),
          children: song.stems.keys.map((name) {
            final isMuted = studio.mutedStems[name] ?? false;
            final progress = song.duration > 0
                ? currentTime / song.duration
                : 0.0;
            return StemRow(
              name: name,
              isMuted: isMuted,
              progress: progress,
              waveform: studio.waveforms[name],
              onToggleMute: () =>
                  ref.read(studioProvider.notifier).toggleMute(name),
              onSolo: () => ref.read(studioProvider.notifier).solo(name),
            );
          }).toList(),
        ).animate().fadeIn(duration: 300.ms);
    }
  }
}

Future<void> openStemPlayer(BuildContext context, Song song) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      opaque: true,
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

// ─── Small helpers ───

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.accent : AppColors.card,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            size: 20,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  const _InfoChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.textDisabled,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
