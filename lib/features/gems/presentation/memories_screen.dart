import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/providers.dart';
import '../data/gallery_service.dart';
import '../data/queue_repository.dart';
import 'widgets/sync_status_chip.dart';

/// Local rows decide which actions are safe. A gem that reached the server is
/// never deleted by the app; it can only be withdrawn while still in review.
bool memoryCanSendNow(GemSubmission row) =>
    row.status == 'pending' || row.status == 'failed';

bool memoryCanDeleteLocally(GemSubmission row) =>
    row.serverId == null &&
    const {'draft', 'pending', 'failed', 'rejected_local'}.contains(row.status);

bool memoryCanWithdraw(GemSubmission row) =>
    row.serverId != null && row.serverStatus == 'in_review';

/// Third page of the Gems pager. It reads the same local queue as My
/// submissions, so it works in airplane mode and survives a restart.
class MemoriesScreen extends ConsumerWidget {
  const MemoriesScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  Future<void> _refresh(WidgetRef ref) async {
    try {
      final sync = await ref.read(syncServiceProvider.future);
      await sync.runOnce();
    } on Object {
      // The local grid is still useful when offline.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final submissions = ref.watch(localSubmissionsProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(l10n.memories),
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          tooltip: l10n.back,
          onPressed: onBack,
        ),
      ),
      body: submissions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              errorText(error, l10n),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ),
        data: (items) {
          final width = MediaQuery.sizeOf(context).width;
          final columns = width < 600 ? 3 : (width < 900 ? 5 : 7);
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.photo_library_outlined,
                      size: 56,
                      color: Colors.white54,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.memoriesEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.submitGemBody,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: NotificationListener<OverscrollNotification>(
              onNotification: (notification) {
                if (notification.overscroll < 0 &&
                    notification.dragDetails != null) {
                  onBack();
                }
                return false;
              },
              child: GridView.builder(
                physics: const ClampingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.all(2),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) => MemoryTile(
                  row: items[index],
                  onTap: () => showMemoryViewer(context, items[index]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class MemoryTile extends ConsumerWidget {
  const MemoryTile({super.key, required this.row, required this.onTap});

  final GemSubmission row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(gemPhotosProvider(row.localUuid));

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          photos.when(
            data: (list) {
              if (list.isEmpty) return const _MemoryPlaceholder();
              final file = ref.watch(gemPhotoFileProvider(list.first.relPath));
              return file.when(
                data: (value) => value == null
                    ? const _MemoryPlaceholder()
                    : Image.file(value, fit: BoxFit.cover),
                loading: () => const _MemoryPlaceholder(),
                error: (_, _) => const _MemoryPlaceholder(),
              );
            },
            loading: () => const _MemoryPlaceholder(),
            error: (_, _) => const _MemoryPlaceholder(),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: SyncStatusChip(
              status: row.status,
              serverStatus: row.serverStatus,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showMemoryViewer(BuildContext context, GemSubmission row) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black,
    builder: (_) => _MemoryViewer(submission: row),
  );
}

class _MemoryViewer extends ConsumerStatefulWidget {
  const _MemoryViewer({required this.submission});

  final GemSubmission submission;

  @override
  ConsumerState<_MemoryViewer> createState() => _MemoryViewerState();
}

class _MemoryViewerState extends ConsumerState<_MemoryViewer> {
  File? _file;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final photos = await ref.read(
      gemPhotosProvider(widget.submission.localUuid).future,
    );
    if (photos.isEmpty || !mounted) return;
    final file = await ref.read(
      gemPhotoFileProvider(photos.first.relPath).future,
    );
    if (!mounted) return;
    setState(() => _file = file);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _sendNow() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    try {
      if (widget.submission.status == 'failed') {
        final queue = await ref.read(queueRepositoryProvider.future);
        await queue.resetForRetry(widget.submission.localUuid);
      }
      final sync = await ref.read(syncServiceProvider.future);
      await sync.runOnce();
      if (!mounted) return;
      Navigator.of(context).pop();
    } on Object catch (error) {
      if (!mounted) return;
      _toast(errorText(error, l10n));
      setState(() => _busy = false);
    }
  }

  Future<void> _saveToPhone() async {
    final file = _file;
    if (file == null) return;
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(galleryServiceProvider)
        .saveToPhone(file.path);
    if (!mounted) return;
    switch (result) {
      case SaveResult.saved:
        _toast(l10n.photoSaved);
      case SaveResult.denied:
        _toast(l10n.photoSaveDenied);
      case SaveResult.failed:
        _toast(l10n.photoSaveFailed);
    }
  }

  Future<void> _deleteLocal() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.discardPhotoTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.discardPhoto),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final queue = await ref.read(queueRepositoryProvider.future);
    await queue.deleteSubmission(widget.submission.localUuid);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _withdraw() async {
    final l10n = AppLocalizations.of(context);
    final serverId = widget.submission.serverId;
    if (serverId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deletePendingGem),
        content: Text(l10n.deletePendingConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deletePendingGem),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await ref.read(gemsApiProvider).deletePendingGem(serverId);
      final queue = await ref.read(queueRepositoryProvider.future);
      await queue.deleteSubmission(widget.submission.localUuid);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on Object catch (error) {
      if (!mounted) return;
      _toast(errorText(error, l10n));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final row = widget.submission;
    final locale = Localizations.localeOf(context).languageCode;
    final place = (row.name ?? '').trim().isEmpty
        ? l10n.gemCaptureTitle
        : row.name!.trim();
    final coordinate =
        '${row.lat.toStringAsFixed(4)}, ${row.lng.toStringAsFixed(4)}';

    return Dialog(
      insetPadding: EdgeInsets.zero,
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_file != null)
              Image.file(_file!, fit: BoxFit.contain)
            else
              const Center(
                child: Icon(
                  Icons.image_outlined,
                  size: 64,
                  color: Colors.white54,
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: CircleAvatar(
                backgroundColor: AppColors.surfaceDeep.withValues(alpha: 0.8),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  tooltip: l10n.back,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.82),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            place,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                        SyncStatusChip(
                          status: row.status,
                          serverStatus: row.serverStatus,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${formatDate(row.capturedAt, locale)} · $coordinate',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Colors.white70),
                    ),
                    if ((row.serverNote ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        row.serverNote!,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.goldBright),
                      ),
                    ],
                    if ((row.lastError ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        row.lastError!,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.danger),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (_file != null)
                          TextButton.icon(
                            onPressed: _saveToPhone,
                            icon: const Icon(Icons.download),
                            label: Text(l10n.saveToPhone),
                          ),
                        if (memoryCanSendNow(row))
                          TextButton.icon(
                            onPressed: _busy ? null : _sendNow,
                            icon: const Icon(Icons.send),
                            label: Text(l10n.sendNow),
                          ),
                        if (memoryCanDeleteLocally(row))
                          TextButton.icon(
                            onPressed: _busy ? null : _deleteLocal,
                            icon: const Icon(Icons.delete_outline),
                            label: Text(l10n.syncDelete),
                          ),
                        if (memoryCanWithdraw(row))
                          TextButton.icon(
                            onPressed: _busy ? null : _withdraw,
                            icon: const Icon(Icons.delete_outline),
                            label: Text(l10n.deletePendingGem),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemoryPlaceholder extends StatelessWidget {
  const _MemoryPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surfaceDeep,
    child: const Icon(Icons.image_outlined, color: Colors.white38),
  );
}
