import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/admin_data.dart';

class AdminHubScreen extends ConsumerWidget {
  const AdminHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(adminSummaryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminConsole)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminSummaryProvider.future),
        child: ListView(
          padding: Responsive.pagePadding(context, top: 16, bottom: 32),
          children: [
            Text(
              l10n.adminConsoleSubtitle,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            summary.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: LoadingState(),
              ),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminSummaryProvider),
              ),
              data: (data) {
                final cards = <Widget>[
                  _SummaryCard(
                    icon: Icons.diamond_outlined,
                    label: l10n.adminSummaryPendingGems,
                    value: formatNumber(data.pendingGems),
                    color: AppColors.purple,
                  ),
                  _SummaryCard(
                    icon: Icons.confirmation_number_outlined,
                    label: l10n.adminSummaryBookingsToday,
                    value: formatNumber(data.bookingsToday),
                    color: AppColors.skyDeep,
                  ),
                  _SummaryCard(
                    icon: Icons.payments_outlined,
                    label: l10n.adminSummaryRevenueToday,
                    value: formatNpr(data.revenueTodayNpr),
                    color: AppColors.forest,
                  ),
                  _SummaryCard(
                    icon: Icons.storefront_outlined,
                    label: l10n.adminSummaryOperators,
                    value: formatNumber(data.operators),
                    color: AppColors.goldDeep,
                  ),
                ];
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth < 340 ? 1 : 2;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: cards.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        // A fixed extent keeps the tiles the same height at
                        // every text scale instead of squeezing the labels.
                        mainAxisExtent: Responsive.scaled(context, 92),
                      ),
                      itemBuilder: (context, index) => cards[index],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 24),
            _AdminTile(
              icon: Icons.diamond_outlined,
              color: AppColors.purple,
              title: l10n.adminGems,
              subtitle: l10n.adminGemsSubtitle,
              onTap: () => context.push('/admin/gems'),
            ),
            _AdminTile(
              icon: Icons.receipt_long_outlined,
              color: AppColors.skyDeep,
              title: l10n.adminBookings,
              subtitle: l10n.adminBookingsSubtitle,
              onTap: () => context.push('/admin/bookings'),
            ),
            _AdminTile(
              icon: Icons.celebration_outlined,
              color: AppColors.goldDeep,
              title: l10n.adminEvents,
              subtitle: l10n.adminEventsSubtitle,
              onTap: () => context.push('/admin/events'),
            ),
            _AdminTile(
              icon: Icons.hotel_outlined,
              color: AppColors.forest,
              title: l10n.adminHotels,
              subtitle: l10n.adminHotelsSubtitle,
              onTap: () => context.push('/admin/hotels'),
            ),
            _AdminTile(
              icon: Icons.account_balance_outlined,
              color: AppColors.goldDeep,
              title: l10n.adminSites,
              subtitle: l10n.adminSitesSubtitle,
              onTap: () => context.push('/admin/sites'),
            ),
            _AdminTile(
              icon: Icons.people_outline,
              color: AppColors.forestLight,
              title: l10n.adminUsers,
              subtitle: l10n.adminUsersSubtitle,
              onTap: () => context.push('/admin/users'),
            ),
            _AdminTile(
              icon: Icons.policy_outlined,
              color: AppColors.muted,
              title: l10n.adminAudit,
              subtitle: l10n.adminAuditSubtitle,
              onTap: () => context.push('/admin/audit'),
            ),
            _AdminTile(
              icon: Icons.storefront_outlined,
              color: AppColors.purpleAccent,
              title: l10n.operatorSitesTitle,
              subtitle: l10n.operatorAllSitesNote,
              onTap: () => context.push('/operator'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 20),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  const _AdminTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
