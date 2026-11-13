import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import '../sites/data/sites_data.dart';

class TicketsScreen extends ConsumerWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sites = ref.watch(sitesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tickets),
        actions: [
          IconButton(
            tooltip: l10n.search,
            onPressed: () => context.push('/search'),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(sitesProvider);
          await ref.read(sitesProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.purple,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.creamLight.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.confirmation_number_outlined,
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.myTickets,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: AppColors.creamLight),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.noTickets,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.gold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.noTicketsBody,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppColors.creamLight.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: l10n.buyTickets),
            const SizedBox(height: 12),
            sites.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: LoadingState(),
              ),
              error: (error, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: ErrorState(
                  message: errorText(error, l10n),
                  retryLabel: l10n.retry,
                  onRetry: () => ref.invalidate(sitesProvider),
                ),
              ),
              data: (items) => Column(
                children: [
                  for (final site in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TicketSiteTile(site: site),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketSiteTile extends StatelessWidget {
  const _TicketSiteTile({required this.site});

  final SiteSummary site;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/sites/${site.id}'),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              AppNetworkImage(
                url: site.photoUrl,
                width: 72,
                height: 72,
                borderRadius: 12,
                placeholderIcon: Icons.account_balance_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      site.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      site.address ?? l10n.heritageSites,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      site.priceFromNpr == null
                          ? l10n.bookingSoon
                          : l10n.priceFrom(formatNpr(site.priceFromNpr)),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.purple,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.purple.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward,
                  size: 18,
                  color: AppColors.purple,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
