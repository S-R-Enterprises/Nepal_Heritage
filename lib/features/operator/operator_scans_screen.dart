import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/operator_data.dart';

class OperatorScansScreen extends ConsumerWidget {
  const OperatorScansScreen({super.key, this.siteId});

  final int? siteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final scans = ref.watch(operatorScansProvider(siteId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.operatorScansTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(operatorScansProvider(siteId).future),
        child: scans.when(
          loading: () => const LoadingState(),
          error: (error, _) => ListView(
            children: [
              ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(operatorScansProvider(siteId)),
              ),
            ],
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return ListView(
                children: [
                  EmptyState(
                    icon: Icons.fact_check_outlined,
                    title: l10n.operatorScansEmpty,
                    body: l10n.operatorScansEmptyBody,
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final scan = rows[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.creamDark,
                      child: Text(
                        initialsOf(scan.visitorName),
                        style: const TextStyle(
                          color: AppColors.forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(scan.visitorName),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${scan.siteName} · ${scan.ticketTypeName}'),
                          Text(
                            scan.scannedByName == null
                                ? formatDate(scan.usedAt, locale)
                                : l10n.operatorScannedBy(
                                    scan.scannedByName!,
                                  ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    trailing: Text(
                      formatDate(scan.usedAt, locale),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
