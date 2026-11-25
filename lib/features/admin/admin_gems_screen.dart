import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/admin_data.dart';

class AdminGemsScreen extends ConsumerStatefulWidget {
  const AdminGemsScreen({super.key});

  @override
  ConsumerState<AdminGemsScreen> createState() => _AdminGemsScreenState();
}

class _AdminGemsScreenState extends ConsumerState<AdminGemsScreen> {
  String _status = 'pending';
  String _q = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  AdminGemFilter get _filter => AdminGemFilter(status: _status, q: _q);

  Future<void> _review(AdminGem gem, String decision) async {
    final l10n = AppLocalizations.of(context);
    final note = await showDialog<String>(
      context: context,
      builder: (context) => _ReviewDialog(decision: decision),
    );
    if (note == null) return;

    try {
      await ref
          .read(adminRepositoryProvider)
          .reviewGem(gem.id, decision: decision, reviewNote: note);
      ref.invalidate(adminGemsProvider(_filter));
      ref.invalidate(adminSummaryProvider);
      if (!mounted) return;
      final message = switch (decision) {
        'approved' => l10n.adminGemApproved,
        'rejected' => l10n.adminGemRejected,
        _ => l10n.adminGemNeedsChangesDone,
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final gems = ref.watch(adminGemsProvider(_filter));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminGems)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.adminGemSearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.cancel,
                        onPressed: () {
                          _search.clear();
                          setState(() => _q = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
              onSubmitted: (value) => setState(() => _q = value.trim()),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final status in const [
                  'pending',
                  'approved',
                  'rejected',
                  'needs_changes',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_statusLabel(status, l10n)),
                      selected: _status == status,
                      onSelected: (_) => setState(() => _status = status),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: gems.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminGemsProvider(_filter)),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return EmptyState(
                    icon: Icons.diamond_outlined,
                    title: l10n.adminGemQueueEmpty,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.refresh(adminGemsProvider(_filter).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final gem = rows[index];
                      return _GemCard(
                        gem: gem,
                        locale: locale,
                        onDecision: (decision) => _review(gem, decision),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _statusLabel(String status, AppLocalizations l10n) {
  switch (status) {
    case 'approved':
      return l10n.statusApproved;
    case 'rejected':
      return l10n.statusRejected;
    case 'needs_changes':
      return l10n.statusNeedsChanges;
    default:
      return l10n.statusPending;
  }
}

class _GemCard extends StatelessWidget {
  const _GemCard({
    required this.gem,
    required this.locale,
    required this.onDecision,
  });

  final AdminGem gem;
  final String locale;
  final ValueChanged<String> onDecision;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: gem.coverUrl == null
                        ? Container(
                            color: AppColors.creamDark,
                            child: const Icon(
                              Icons.diamond_outlined,
                              color: AppColors.purple,
                            ),
                          )
                        : AppNetworkImage(url: gem.coverUrl!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gem.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${gemCategoryLabel(gem.category, l10n)} · '
                        '${formatDate(gem.createdAt, locale)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.adminGemBy(gem.submittedBy),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                InfoPill(
                  icon: Icons.circle,
                  label: _statusLabel(gem.status, l10n),
                  color: switch (gem.status) {
                    'approved' => AppColors.success,
                    'rejected' => AppColors.danger,
                    'needs_changes' => AppColors.goldDeep,
                    _ => AppColors.purple,
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              gem.description,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            // Capture evidence must be visible before an editor decides.
            if (gem.flags.isNotEmpty ||
                gem.accuracyM != null ||
                gem.isMocked ||
                gem.isSacred) ...[
              const SizedBox(height: 10),
              Text(
                l10n.adminGemReviewFlags,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (gem.accuracyM != null)
                    InfoPill(
                      icon: Icons.gps_fixed,
                      label: l10n.gpsAccuracy(
                        gem.accuracyM!.round().toString(),
                      ),
                      color: gem.accuracyM! > 30
                          ? AppColors.danger
                          : AppColors.success,
                    ),
                  if (gem.capturedAt != null)
                    InfoPill(
                      icon: Icons.schedule,
                      label: formatDate(gem.capturedAt, locale),
                      color: AppColors.muted,
                    ),
                  for (final flag in gem.flags)
                    InfoPill(
                      icon: Icons.flag_outlined,
                      label: flag.replaceAll('_', ' '),
                      color: AppColors.goldDeep,
                    ),
                ],
              ),
            ],
            if (gem.reviewNote != null && gem.reviewNote!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                gem.reviewNote!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            if (gem.status == 'pending') ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => onDecision('approved'),
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(l10n.adminGemApprove),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => onDecision('needs_changes'),
                    icon: const Icon(Icons.edit_note, size: 18),
                    label: Text(l10n.adminGemNeedsChanges),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => onDecision('rejected'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    icon: const Icon(Icons.close, size: 18),
                    label: Text(l10n.adminGemReject),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({required this.decision});

  final String decision;

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();

  bool get _requireNote => widget.decision != 'approved';

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(switch (widget.decision) {
        'approved' => l10n.adminGemApprove,
        'rejected' => l10n.adminGemReject,
        _ => l10n.adminGemNeedsChanges,
      }),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 440),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.adminGemReviewBody,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: l10n.adminGemReviewNote,
                  helperText: _requireNote
                      ? l10n.adminGemReviewNoteRequired
                      : l10n.adminGemReviewNoteHint,
                ),
                validator: (value) =>
                    _requireNote && (value ?? '').trim().length < 3
                    ? l10n.adminGemReviewNoteRequired
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(_note.text.trim());
          },
          child: Text(l10n.adminConfirmDecision),
        ),
      ],
    );
  }
}
