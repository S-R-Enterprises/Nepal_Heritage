import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/providers.dart';
import '../data/queue_repository.dart';
import 'widgets/sync_status_chip.dart';

/// The local queue is the source of truth here. Server-side editor decisions
/// are pulled in on refresh and merged into these rows.
class MySubmissionsScreen extends ConsumerWidget {
  const MySubmissionsScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    try {
      final sync = await ref.read(syncServiceProvider.future);
      // runOnce also pulls the latest editor decisions from /gems/mine.
      await sync.runOnce();
    } on Object {
      // Best-effort: the local list is still shown.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final submissions = ref.watch(localSubmissionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.mySubmissions),
        backgroundColor: AppColors.background,
        actions: [
          IconButton(
            tooltip: l10n.syncRefresh,
            onPressed: () => _refresh(ref),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: MediaQuery.sizeOf(context).width < 360
          ? FloatingActionButton(
              tooltip: l10n.gemCaptureTitle,
              backgroundColor: AppColors.goldBright,
              foregroundColor: AppColors.onGold,
              child: const Icon(Icons.diamond_outlined),
              onPressed: () => context.push('/gems/new'),
            )
          : FloatingActionButton.extended(
              backgroundColor: AppColors.goldBright,
              foregroundColor: AppColors.onGold,
              icon: const Icon(Icons.diamond_outlined),
              label: Text(l10n.gemCaptureTitle),
              onPressed: () => context.push('/gems/new'),
            ),
      body: submissions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(errorText(error, l10n))),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.diamond_outlined,
                      size: 56,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.noGems,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.submitGemBody,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _SubmissionTile(submission: items[index]),
            ),
          );
        },
      ),
    );
  }
}

class _SubmissionTile extends ConsumerWidget {
  const _SubmissionTile({required this.submission});

  final GemSubmission submission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDraft = submission.status != 'sent';

    return Material(
      color: AppColors.surfaceRaised,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (!isDraft && int.tryParse(submission.serverId ?? '') != null) {
            context.push('/gems/${submission.serverId}');
          } else {
            context.push('/gems/new/${submission.localUuid}/details');
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Thumb(localUuid: submission.localUuid),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            submission.name ?? l10n.gemCaptureTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        SyncStatusChip(
                          status: submission.status,
                          serverStatus: submission.serverStatus,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${submission.lat.toStringAsFixed(4)}, '
                      '${submission.lng.toStringAsFixed(4)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    if (submission.serverNote != null &&
                        submission.serverNote!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        submission.serverNote!,
                        maxLines: 2,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.goldDeep,
                        ),
                      ),
                    ],
                    if (submission.lastError != null &&
                        submission.lastError!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        submission.lastError!,
                        maxLines: 2,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      children: [
                        if (submission.status == 'failed' ||
                            submission.status == 'rejected_local')
                          TextButton(
                            onPressed: () async {
                              final queue = await ref.read(
                                queueRepositoryProvider.future,
                              );
                              await queue.resetForRetry(submission.localUuid);
                              final sync = await ref.read(
                                syncServiceProvider.future,
                              );
                              await sync.runOnce();
                            },
                            child: Text(l10n.syncRetry),
                          ),
                        if (isDraft)
                          TextButton.icon(
                            onPressed: () => context.push(
                              '/gems/new/${submission.localUuid}/capture',
                            ),
                            icon: const Icon(
                              Icons.add_a_photo_outlined,
                              size: 16,
                            ),
                            label: Text(l10n.addAnotherPhoto),
                          ),
                        if (submission.status == 'draft' ||
                            submission.status == 'failed' ||
                            submission.status == 'rejected_local')
                          TextButton.icon(
                            onPressed: () async {
                              final queue = await ref.read(
                                queueRepositoryProvider.future,
                              );
                              await queue.deleteSubmission(
                                submission.localUuid,
                              );
                            },
                            icon: const Icon(Icons.delete_outline, size: 16),
                            label: Text(l10n.syncDelete),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends ConsumerWidget {
  const _Thumb({required this.localUuid});

  final String localUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(gemPhotosProvider(localUuid));
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 82,
        height: 92,
        child: photos.when(
          data: (list) {
            if (list.isEmpty) return const _ThumbPlaceholder();
            final file = ref.watch(gemPhotoFileProvider(list.first.relPath));
            return file.when(
              data: (f) => f == null
                  ? const _ThumbPlaceholder()
                  : Image.file(
                      f,
                      width: 82,
                      height: 92,
                      fit: BoxFit.cover,
                      // Decode at roughly 2x the 82x92 display size, not the
                      // full ~1600px camera resolution.
                      cacheWidth: 164,
                      cacheHeight: 184,
                    ),
              loading: () => const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              error: (_, _) => const _ThumbPlaceholder(),
            );
          },
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (_, _) => const _ThumbPlaceholder(),
        ),
      ),
    );
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceDeep,
      child: const Icon(Icons.image_outlined, color: AppColors.muted),
    );
  }
}
