import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/song.dart';
import '../../providers/providers.dart';
import '../../widgets/shared_widgets.dart';
import '../studio/studio_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  int _stemOption = 4;
  bool _isUploading = false;
  String? _openingSongId;

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);
    ref.listen<LibraryState>(libraryProvider, (previous, next) {
      if (next.error == null || next.error == previous?.error || !mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(next.error!)));
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.card,
          onRefresh: () => ref.read(libraryProvider.notifier).refresh(),
          child: CustomScrollView(
            slivers: [
              // ── Header ──
              SliverToBoxAdapter(child: _buildHeader(library)),
              // ── Upload Card ──
              SliverToBoxAdapter(child: _buildUploadCard()),
              // ── Song List ──
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                sliver: library.songs.isEmpty
                    ? SliverToBoxAdapter(child: _buildEmptyState())
                    : SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final song = library.songs[index];
                          return Dismissible(
                            key: ValueKey(song.id),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (_) async {
                              await _deleteSong(song.id);
                              return false;
                            },
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.only(right: 24),
                              alignment: Alignment.centerRight,
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                Iconsax.trash,
                                color: AppColors.error,
                              ),
                            ),
                            child: _SongTile(
                              song: song,
                              index: index,
                              isOpening: _openingSongId == song.id,
                              isDownloading: library.downloadingIds.contains(
                                song.id,
                              ),
                              downloadProgress:
                                  library.downloadProgress[song.id] ?? 0,
                              onTap: () => _openStudio(song),
                              onDownload: song.isOffline
                                  ? null
                                  : () => ref
                                        .read(libraryProvider.notifier)
                                        .downloadSong(song),
                              onDelete: () => _deleteSong(song.id),
                            ),
                          );
                        }, childCount: library.songs.length),
                      ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(LibraryState library) {
    return Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          AppColors.accentGradient.createShader(bounds),
                      child: Text(
                        'SoundForge',
                        style: Theme.of(
                          context,
                        ).textTheme.displayLarge?.copyWith(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Your Studio Sessions',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(width: 8),
                        _ConnectionBadge(isOnline: library.isOnline),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  _IconBtn(
                    icon: Iconsax.refresh,
                    onTap: () => ref.read(libraryProvider.notifier).refresh(),
                  ),
                  const SizedBox(width: 8),
                  _IconBtn(icon: Iconsax.link, onTap: _showUrlModal),
                ],
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, curve: Curves.easeOut)
        .slideY(begin: -0.1, end: 0);
  }

  Widget _buildUploadCard() {
    return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: GlassCard(
            child: Stack(
              children: [
                // Warm glow
                Positioned(
                  top: -30,
                  right: -30,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accent.withValues(alpha: 0.25),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // Content
                _isUploading
                    ? _buildUploadingState()
                    : Column(
                        children: [
                          // Icon
                          Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  gradient: AppColors.accentGradient,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.accent.withValues(
                                        alpha: 0.4,
                                      ),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Iconsax.music_square,
                                  color: Colors.white,
                                  size: 32,
                                ),
                              )
                              .animate(onPlay: (c) => c.repeat(reverse: true))
                              .scale(
                                begin: const Offset(1, 1),
                                end: const Offset(1.05, 1.05),
                                duration: 2000.ms,
                              ),
                          const SizedBox(height: 20),
                          Text(
                            'New Project',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 16),
                          // Stem count toggle
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _StemOptionChip(
                                label: '4 Stems',
                                selected: _stemOption == 4,
                                onTap: () => setState(() => _stemOption = 4),
                              ),
                              const SizedBox(width: 12),
                              _StemOptionChip(
                                label: '6 Stems',
                                selected: _stemOption == 6,
                                onTap: () => setState(() => _stemOption = 6),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          // Upload button
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _handleUpload,
                              icon: const Icon(Iconsax.folder_open),
                              label: const Text('Select Audio File'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                                foregroundColor: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 500.ms, delay: 100.ms)
        .slideY(begin: 0.05, end: 0);
  }

  Widget _buildUploadingState() {
    return Column(
      children: [
        SizedBox(
          width: 60,
          height: 60,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.accent,
            backgroundColor: AppColors.elevated,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Processing Stems...',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'This may take a moment',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Icon(Iconsax.music, size: 48, color: AppColors.textDisabled),
          const SizedBox(height: 16),
          Text(
            'No songs yet',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: AppColors.textDisabled),
          ),
          const SizedBox(height: 4),
          Text(
            'Upload an audio file to get started',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _handleUpload() async {
    setState(() => _isUploading = true);
    try {
      final song = await ref
          .read(libraryProvider.notifier)
          .uploadAndProcess(_stemOption);
      if (song != null && mounted) {
        await _openStudio(song);
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _openStudio(Song song) async {
    setState(() => _openingSongId = song.id);
    try {
      final playableSong = await ref
          .read(libraryProvider.notifier)
          .resolvePlayableSong(song);
      if (!mounted) return;

      ref.read(studioProvider.notifier).loadSong(playableSong);
      setState(() => _openingSongId = null);
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context2, animation, secondaryAnimation) =>
              const StudioScreen(),
          transitionsBuilder: (context3, anim, secondaryAnim, child) {
            return FadeTransition(
              opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted && _openingSongId == song.id) {
        setState(() => _openingSongId = null);
      }
    }
  }

  Future<void> _deleteSong(String id) async {
    final confirmed = await showDeleteModal(context);
    if (confirmed) {
      ref.read(libraryProvider.notifier).deleteSong(id);
    }
  }

  void _showUrlModal() async {
    final notifier = ref.read(libraryProvider.notifier);
    final result = await showInputModal(
      context,
      title: 'Server Connection',
      message: 'Paste your server URL (ngrok or local):',
      initialValue: notifier.currentApiUrl,
    );
    if (result != null && result.isNotEmpty) {
      notifier.updateApiUrl(result);
    }
  }
}

// ─── Sub-widgets ───

class _ConnectionBadge extends StatelessWidget {
  final bool isOnline;
  const _ConnectionBadge({required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (isOnline ? AppColors.success : AppColors.error).withValues(
          alpha: 0.15,
        ),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOnline ? Iconsax.wifi : Iconsax.wifi_square,
            size: 10,
            color: isOnline ? AppColors.success : AppColors.error,
          ),
          const SizedBox(width: 4),
          Text(
            isOnline ? 'Connected' : 'Offline',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: isOnline ? AppColors.success : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _StemOptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _StemOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.textPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected
                ? AppColors.textPrimary
                : AppColors.textDisabled.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.background : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  final Song song;
  final int index;
  final bool isOpening;
  final bool isDownloading;
  final double downloadProgress;
  final VoidCallback onTap;
  final VoidCallback? onDownload;
  final VoidCallback onDelete;

  const _SongTile({
    required this.song,
    required this.index,
    required this.isOpening,
    required this.isDownloading,
    required this.downloadProgress,
    required this.onTap,
    required this.onDownload,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: AppColors.card.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.04),
                  ),
                ),
                child: Row(
                  children: [
                    // BPM badge
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.elevated,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'BPM',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDisabled,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            '${song.bpm.round()}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Title & metadata
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              _MetaChip(label: song.key),
                              const SizedBox(width: 6),
                              _MetaChip(
                                label: song.isOffline ? 'Saved' : 'Cloud',
                                icon: song.isOffline
                                    ? Iconsax.tick_circle
                                    : Iconsax.cloud,
                                color: song.isOffline
                                    ? AppColors.success
                                    : AppColors.textDisabled,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isOpening) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                    if (onDownload != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: isDownloading ? null : onDownload,
                        icon: isDownloading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  value: downloadProgress > 0
                                      ? downloadProgress.clamp(0.0, 1.0)
                                      : null,
                                  color: AppColors.accent,
                                ),
                              )
                            : Icon(
                                Iconsax.document_download,
                                size: 18,
                                color: AppColors.accent,
                              ),
                      ),
                    ],
                    // Delete
                    IconButton(
                      onPressed: onDelete,
                      icon: Icon(
                        Iconsax.trash,
                        size: 18,
                        color: AppColors.textDisabled,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(
          duration: 300.ms,
          delay: Duration(milliseconds: 50 * index),
        )
        .slideX(begin: 0.05, end: 0);
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  const _MetaChip({required this.label, this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (color ?? AppColors.textDisabled).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color ?? AppColors.textDisabled),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color ?? AppColors.textDisabled,
            ),
          ),
        ],
      ),
    );
  }
}
