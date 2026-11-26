import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/background/background_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/providers.dart';
import '../data/queue_repository.dart';
import 'gem_navigation.dart';
import 'widgets/sync_status_chip.dart';

/// Step 2 of the camera flow: add optional details to a saved draft.
class GemDetailsScreen extends ConsumerStatefulWidget {
  const GemDetailsScreen({super.key, required this.localUuid});

  final String localUuid;

  @override
  ConsumerState<GemDetailsScreen> createState() => _GemDetailsScreenState();
}

class _GemDetailsScreenState extends ConsumerState<GemDetailsScreen> {
  final _name = TextEditingController();
  final _note = TextEditingController();
  String _category = 'viewpoint';
  bool _sacred = false;
  bool _saving = false;
  bool _saved = false;
  String? _error;
  bool _initialised = false;
  late final Future<bool> _onlineFuture;

  @override
  void initState() {
    super.initState();
    // One connectivity check for this screen. Recreating the future on every
    // rebuild restarts a platform channel and drops the previous result.
    _onlineFuture = deviceIsOnline();
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _load(GemSubmission submission) {
    if (_initialised) return;
    _initialised = true;
    // Called from build(): assign directly, no setState, so the values are
    // picked up by the widgets built below on this same frame.
    _name.text = submission.name ?? '';
    _note.text = submission.note ?? '';
    _category = submission.category ?? 'viewpoint';
    _sacred = submission.isSacred;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    try {
      final queue = await ref.read(queueRepositoryProvider.future);
      await queue.saveDetails(
        widget.localUuid,
        name: _name.text.trim().isEmpty ? null : _name.text.trim(),
        category: _category,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        isSacred: _sacred,
      );
      await scheduleGemSyncNow();
      final sync = await ref.read(syncServiceProvider.future);
      await sync.runOnce();
      if (!mounted) return;
      setState(() {
        _saved = true;
        _saving = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = errorText(error, l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final submissions = ref.watch(localSubmissionsProvider);
    final photos = ref.watch(gemPhotosProvider(widget.localUuid));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => exitGemFlow(context),
        ),
        title: Text(l10n.gemDetailsTitle),
        backgroundColor: AppColors.background,
      ),
      body: submissions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(errorText(error, l10n))),
        data: (items) {
          GemSubmission? current;
          for (final row in items) {
            if (row.localUuid == widget.localUuid) {
              current = row;
              break;
            }
          }
          if (current == null) {
            return Center(child: Text(l10n.gemSavedNoPhotos));
          }
          _load(current);
          final lat = current.adjLat ?? current.lat;
          final lng = current.adjLng ?? current.lng;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
            children: [
              if (_saved)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_done_outlined,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.saveBanner,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              photos.when(
                data: (list) =>
                    _PhotoPreview(localUuid: widget.localUuid, list: list),
                loading: () => const SizedBox(
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () =>
                    context.push('/gems/new/${widget.localUuid}/capture'),
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(l10n.addAnotherPhoto),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: l10n.placeNameOptional,
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(
                  labelText: l10n.category,
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'viewpoint',
                    child: Text(l10n.categoryViewpoint),
                  ),
                  DropdownMenuItem(
                    value: 'temple',
                    child: Text(l10n.categoryTemple),
                  ),
                  DropdownMenuItem(
                    value: 'eatery',
                    child: Text(l10n.categoryEatery),
                  ),
                  DropdownMenuItem(
                    value: 'trail',
                    child: Text(l10n.categoryTrail),
                  ),
                  DropdownMenuItem(
                    value: 'other',
                    child: Text(l10n.categoryOther),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _note,
                decoration: InputDecoration(
                  labelText: l10n.noteOptional,
                  alignLabelWithHint: true,
                ),
                maxLines: 6,
                maxLength: 5000,
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                value: _sacred,
                onChanged: (value) => setState(() => _sacred = value),
                title: Text(l10n.sacredPrivate),
                subtitle: Text(l10n.sacredPrivateHint),
                activeThumbColor: AppColors.goldBright,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: AppColors.cyanDeep.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.pin_drop_outlined,
                        color: AppColors.cyan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '±${current.accuracyM.toStringAsFixed(0)} m',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SyncStatusChip(
                      status: current.status,
                      serverStatus: current.serverStatus,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FutureBuilder<bool>(
                future: _onlineFuture,
                builder: (context, snapshot) {
                  final online = snapshot.data ?? false;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedButton.icon(
                        onPressed: online
                            ? () => context.push(
                                '/gems/new/${widget.localUuid}/pin',
                              )
                            : null,
                        icon: const Icon(Icons.edit_location_alt_outlined),
                        label: Text(l10n.adjustPin),
                      ),
                      if (!online && snapshot.hasData)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            l10n.pinOnlineOnly,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.goldDeep,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              Text(
                l10n.reviewNotice,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: AppColors.danger)),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: _saved
              ? LayoutBuilder(
                  builder: (context, constraints) {
                    final saveButton = OutlinedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        l10n.save,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                    final backButton = FilledButton.icon(
                      onPressed: () => exitGemFlow(context),
                      icon: const Icon(Icons.arrow_back),
                      label: Text(
                        l10n.backToHiddenGems,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                    if (constraints.maxWidth < 420) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(width: double.infinity, child: saveButton),
                          const SizedBox(height: 8),
                          SizedBox(width: double.infinity, child: backButton),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: saveButton),
                        const SizedBox(width: 12),
                        Expanded(child: backButton),
                      ],
                    );
                  },
                )
              : FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: Text(l10n.save),
                ),
        ),
      ),
    );
  }
}

class _PhotoPreview extends ConsumerWidget {
  const _PhotoPreview({required this.localUuid, required this.list});

  final String localUuid;
  final List<GemPhotoLocal> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (list.isEmpty) {
      return const SizedBox(
        height: 220,
        child: Center(child: Icon(Icons.image_outlined, size: 48)),
      );
    }
    final first = ref.watch(gemPhotoFileProvider(list.first.relPath));
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: first.when(
        data: (file) => file == null
            ? const SizedBox(
                height: 220,
                child: Icon(Icons.image_outlined, size: 48),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final pixelRatio = MediaQuery.devicePixelRatioOf(context);
                  final decodeWidth = constraints.maxWidth.isFinite
                      ? (constraints.maxWidth * pixelRatio).round().clamp(1, 2048)
                      : 2048;
                  return Image.file(
                    file,
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    cacheWidth: decodeWidth,
                    cacheHeight: (220 * pixelRatio).round().clamp(1, 2048),
                  );
                },
              ),
        loading: () => const SizedBox(
          height: 220,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => const SizedBox(
          height: 220,
          child: Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}
