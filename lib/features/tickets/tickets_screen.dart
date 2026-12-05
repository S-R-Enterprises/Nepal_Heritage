import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import '../sites/data/sites_data.dart';
import '../bookings/data/bookings_data.dart';

class TicketsScreen extends ConsumerWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bookings = ref.watch(myBookingsProvider);
    final sites = ref.watch(sitesProvider);
    final gutter = Responsive.gutter(context);
    final snapshot = bookings.value;
    final bookingsList = snapshot?.bookings ?? const <Booking>[];
    final pending = bookingsList.where((booking) => booking.isPending).toList();
    final paid = bookingsList.where((booking) => booking.isPaid).toList();
    final history = bookingsList
        .where(
          (booking) =>
              booking.status == 'expired' ||
              booking.status == 'cancelled' ||
              booking.status == 'refunded',
        )
        .toList();
    final validTickets = bookingsList
        .expand((booking) => booking.tickets)
        .where((ticket) => ticket.status == 'valid')
        .length;

    // Bookings and sites are unbounded, so build only the rows on screen.
    // Fixed headers/states use SliverToBoxAdapter and keep the same spacing.
    final content = <Widget>[
      SliverToBoxAdapter(
        child: _BookingsHero(
          validTickets: validTickets,
          pending: pending.length,
        ),
      ),
      if (snapshot?.isOffline ?? false) ...[
        const SliverToBoxAdapter(child: SizedBox(height: 10)),
        SliverToBoxAdapter(
          child: _OfflineBanner(message: l10n.offlineBookings),
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
      if (bookings.isLoading && snapshot == null)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 34),
            child: LoadingState(),
          ),
        )
      else if (bookings.hasError && snapshot == null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: ErrorState(
              message: errorText(bookings.error!, l10n),
              retryLabel: l10n.retry,
              onRetry: () => ref.invalidate(myBookingsProvider),
            ),
          ),
        )
      else if (bookingsList.isEmpty)
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.confirmation_number_outlined,
            title: l10n.noBookings,
            body: l10n.noBookingsBody,
            action: FilledButton.icon(
              onPressed: () => context.push('/sites'),
              icon: const Icon(Icons.account_balance_outlined, size: 18),
              label: Text(l10n.bookTickets),
            ),
          ),
        )
      else ...[
        if (pending.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SectionHeader(title: l10n.statusAwaitingPayment),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverList.builder(
            itemCount: pending.length,
            itemBuilder: (context, index) {
              final booking = pending[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BookingCard(
                  booking: booking,
                  onTap: () => context.push('/bookings/${booking.id}/pay'),
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
        ],
        if (paid.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(title: l10n.yourTickets)),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverList.builder(
            itemCount: paid.length,
            itemBuilder: (context, index) {
              final booking = paid[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BookingCard(
                  booking: booking,
                  onTap: booking.tickets.isEmpty
                      ? null
                      : () => _openFirstTicket(context, booking),
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
        ],
        if (history.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(title: l10n.bookingHistory)),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverList.builder(
            itemCount: history.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _BookingCard(
                booking: history[index],
                compact: true,
                onTap: null,
              ),
            ),
          ),
        ],
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 18)),
      SliverToBoxAdapter(child: SectionHeader(title: l10n.buyTickets)),
      const SliverToBoxAdapter(child: SizedBox(height: 10)),
      sites.when(
        loading: () => const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: LoadingState(),
          ),
        ),
        error: (error, _) => SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: ErrorState(
              message: errorText(error, l10n),
              retryLabel: l10n.retry,
              onRetry: () => ref.invalidate(sitesProvider),
            ),
          ),
        ),
        data: (items) => SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TicketSiteTile(site: items[index]),
          ),
        ),
      ),
    ];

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
          ref.invalidate(myBookingsProvider);
          ref.invalidate(sitesProvider);
          await ref.read(myBookingsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 32),
              sliver: SliverMainAxisGroup(slivers: content),
            ),
          ],
        ),
      ),
    );
  }

  void _openFirstTicket(BuildContext context, Booking booking) {
    final tickets = booking.tickets;
    if (tickets.isEmpty) {
      context.push('/bookings/${booking.id}/pay');
      return;
    }
    context.push('/tickets/${tickets.first.id}');
  }
}

class _BookingsHero extends StatelessWidget {
  const _BookingsHero({required this.validTickets, required this.pending});

  final int validTickets;
  final int pending;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final compact = Responsive.isCompact(context);

    return Container(
      padding: EdgeInsets.all(compact ? 16 : 18),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 50 : 58,
            height: compact ? 50 : 58,
            decoration: BoxDecoration(
              color: AppColors.creamLight.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              color: AppColors.gold,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.myTickets,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.creamLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  validTickets > 0
                      ? l10n.ticketsCount(validTickets)
                      : l10n.noTickets,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pending > 0 ? l10n.statusAwaitingPayment : l10n.noTicketsBody,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.creamLight.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.32)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: AppColors.goldDeep,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.onTap,
    this.compact = false,
  });

  final Booking booking;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final statusColor = _bookingStatusColor(booking.status);
    final ticketRows = <({int id, String name, String status})>[
      for (final item in booking.items)
        for (final ticket in item.tickets)
          (id: ticket.id, name: item.name, status: ticket.status),
    ];

    final card = Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              AppNetworkImage(
                url: booking.site?.photoUrl,
                width: Responsive.cardWidth(context, 54),
                height: Responsive.cardWidth(context, 54),
                borderRadius: 12,
                placeholderIcon: Icons.account_balance_outlined,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.site?.name ?? l10n.bookingLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.bookingRef(booking.id),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Flexible(
                          child: _StatusChip(
                            label: bookingStatusLabel(booking.status, l10n),
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            formatDate(booking.visitDate, locale),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatNpr(booking.totalNpr),
                        maxLines: 1,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.purple,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.ticketsCount(booking.ticketCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (booking.isPending) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  booking.isHoldActive
                      ? Icons.timer_outlined
                      : Icons.timer_off_outlined,
                  size: 16,
                  color: booking.isHoldActive
                      ? AppColors.goldDeep
                      : AppColors.danger,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    booking.isHoldActive
                        ? l10n.holdExpiresIn(_holdLabel(booking))
                        : l10n.holdExpired,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: booking.isHoldActive
                          ? AppColors.muted
                          : AppColors.danger,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    l10n.resumePayment,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.purple,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.purple,
                ),
              ],
            ),
          ],
          if (!compact && ticketRows.isNotEmpty && booking.isPaid) ...[
            const Divider(height: 20),
            for (final row in ticketRows)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => context.push('/tickets/${row.id}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.qr_code_2,
                            size: 18,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            row.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            ticketStatusLabel(row.status, l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: _ticketStatusColor(row.status),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          size: 17,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: card,
      ),
    );
  }

  String _holdLabel(Booking booking) {
    final hold = booking.holdExpiresAt;
    if (hold == null) return '—';
    final remaining = hold.difference(DateTime.now());
    if (remaining.isNegative) return '00:00';
    final minutes = remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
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
                width: Responsive.cardWidth(
                  context,
                  Responsive.isCompact(context) ? 62 : 72,
                ),
                height: Responsive.cardWidth(
                  context,
                  Responsive.isCompact(context) ? 62 : 72,
                ),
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
                          ? l10n.bookTickets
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
                width: Responsive.cardWidth(context, 36),
                height: Responsive.cardWidth(context, 36),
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

Color _bookingStatusColor(String status) {
  switch (status) {
    case 'paid':
      return AppColors.success;
    case 'pending':
      return AppColors.goldDeep;
    case 'refunded':
      return AppColors.skyDeep;
    default:
      return AppColors.danger;
  }
}

Color _ticketStatusColor(String status) {
  switch (status) {
    case 'used':
      return AppColors.skyDeep;
    case 'expired':
    case 'cancelled':
      return AppColors.danger;
    default:
      return AppColors.success;
  }
}
