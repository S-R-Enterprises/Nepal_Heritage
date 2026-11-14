import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/admin_data.dart';

class AdminAuditScreen extends ConsumerStatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  ConsumerState<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends ConsumerState<AdminAuditScreen> {
  String _q = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AuditEntry> _filtered(List<AuditEntry> entries) {
    final query = _q.toLowerCase();
    if (query.isEmpty) return entries;
    return entries.where((entry) {
      return entry.action.toLowerCase().contains(query) ||
          entry.targetType.toLowerCase().contains(query) ||
          (entry.actorName ?? '').toLowerCase().contains(query) ||
          (entry.actorEmail ?? '').toLowerCase().contains(query) ||
          entry.details.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final entries = ref.watch(adminAuditProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminAudit)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.adminAuditSearchHint,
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
              onChanged: (value) => setState(() => _q = value.trim()),
            ),
          ),
          Expanded(
            child: entries.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminAuditProvider),
              ),
              data: (rows) {
                final filtered = _filtered(rows);
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.policy_outlined,
                    title: l10n.adminNoAudit,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(adminAuditProvider.future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final entry = filtered[index];
                      return _AuditCard(entry: entry, locale: locale);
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

class _AuditCard extends StatelessWidget {
  const _AuditCard({required this.entry, required this.locale});

  final AuditEntry entry;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, color) = _iconFor(entry.targetType);
    final actor = entry.actorName ?? entry.actorEmail;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.action,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.adminAuditTarget(entry.targetType, entry.targetId),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    actor == null || actor.isEmpty
                        ? l10n.adminAuditSystem
                        : l10n.adminAuditBy(actor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (entry.details.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      entry.details,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatDate(entry.createdAt, locale),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

(IconData, Color) _iconFor(String targetType) {
  switch (targetType) {
    case 'gem':
      return (Icons.diamond_outlined, AppColors.purple);
    case 'booking':
      return (Icons.receipt_long_outlined, AppColors.skyDeep);
    case 'user':
      return (Icons.people_outline, AppColors.forest);
    case 'hotel':
      return (Icons.hotel_outlined, AppColors.goldDeep);
    case 'event':
      return (Icons.celebration_outlined, AppColors.purpleAccent);
    case 'site':
    case 'ticket_type':
      return (Icons.storefront_outlined, AppColors.forestLight);
    default:
      return (Icons.policy_outlined, AppColors.muted);
  }
}
