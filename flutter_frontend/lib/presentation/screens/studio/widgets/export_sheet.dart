import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/song.dart';
import '../../../providers/providers.dart';

Future<void> showExportSheet(
  BuildContext context, {
  required Song song,
  required StudioState studio,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ExportSheet(song: song, studio: studio),
  );
}

class _ExportSheet extends ConsumerStatefulWidget {
  final Song song;
  final StudioState studio;

  const _ExportSheet({required this.song, required this.studio});

  @override
  ConsumerState<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<_ExportSheet> {
  late final Set<String> _selected = widget.song.stems.keys.toSet();
  bool _isSharingFiles = false;
  bool _isSharingMix = false;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final studio = ref.watch(studioProvider);

    return Container(
      padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 20),
      decoration: BoxDecoration(
        color: AppColors.elevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: AppColors.accentGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Iconsax.document_download, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                'Export Stems',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Iconsax.close_circle),
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...widget.song.stems.keys.map(_buildStemToggle),
          const SizedBox(height: 18),
          if (studio.error != null) ...[
            Text(
              studio.error!,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
            const SizedBox(height: 10),
          ],
          if (_selected.length > 1)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: studio.isExporting || _isSharingMix
                    ? null
                    : _shareMix,
                icon: _isSharingMix || studio.isExporting
                    ? _buttonSpinner()
                    : const Icon(Iconsax.layer),
                label: Text('Share Merged Mix (${_selected.length})'),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isSharingFiles ? null : _shareIndividualFiles,
              icon: _isSharingFiles
                  ? _buttonSpinner()
                  : const Icon(Iconsax.document_download),
              label: Text(
                _selected.length > 1 ? 'Share Individual Files' : 'Share File',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStemToggle(String stemName) {
    final selected = _selected.contains(stemName);
    final color = AppColors.stemColor(stemName);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            if (selected) {
              _selected.remove(stemName);
            } else {
              _selected.add(stemName);
            }
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.16)
                : Colors.black.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stemName[0].toUpperCase() + stemName.substring(1),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                selected ? Iconsax.tick_circle : Iconsax.add_circle,
                color: selected ? color : AppColors.textDisabled,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttonSpinner() {
    return const SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
    );
  }

  Future<void> _shareIndividualFiles() async {
    if (_selected.isEmpty) return;
    setState(() => _isSharingFiles = true);

    try {
      final files = await ref
          .read(downloadServiceProvider)
          .prepareStemFiles(widget.song, _selected);
      if (files.isEmpty) return;

      await Share.shareXFiles(
        files.map((file) => XFile(file.path)).toList(),
        subject: widget.song.title,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isSharingFiles = false);
    }
  }

  Future<void> _shareMix() async {
    if (_selected.length < 2) return;
    setState(() => _isSharingMix = true);

    try {
      final file = await ref
          .read(studioProvider.notifier)
          .exportMix(_selected.toList(growable: false));
      if (file == null) return;

      await Share.shareXFiles([XFile(file.path)], subject: widget.song.title);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isSharingMix = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.toString())));
  }
}
