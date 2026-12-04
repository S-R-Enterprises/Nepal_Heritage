import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/sites_data.dart';

class SiteDetailScreen extends ConsumerWidget {
  const SiteDetailScreen({super.key, required this.siteId});

  final int siteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final site = ref.watch(siteDetailProvider(siteId));

    return site.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(siteDetailProvider(siteId)),
        ),
      ),
      data: (data) {
        final cover = data.photos.isEmpty ? null : data.photos.first.url;
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 300,
                backgroundColor: AppColors.forest,
                foregroundColor: AppColors.creamLight,
                leading: IconButton(
                  tooltip: l10n.back,
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                  icon: const Icon(Icons.arrow_back),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(
                        url: cover,
                        placeholderIcon: Icons.account_balance_outlined,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xCC211D15)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                sliver: SliverList.list(
                  children: [
                    if (data.unescoListed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: VerifiedBadge(label: l10n.unesco),
                      ),
                    Text(
                      data.name,
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    if (data.nameNe != null && data.nameNe!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        data.nameNe!,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: AppColors.muted),
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (data.address != null)
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 16,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              data.address!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        InfoPill(
                          icon: Icons.account_balance_outlined,
                          label: heritageTypeLabel(
                            data.heritageType,
                            l10n,
                          ),
                          color: AppColors.purple,
                        ),
                        if (data.priceFromNpr != null)
                          InfoPill(
                            icon: Icons.sell_outlined,
                            label: l10n.priceFrom(
                              formatNumber(data.priceFromNpr),
                            ),
                            color: AppColors.goldDeep,
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      l10n.about,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data.description,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(height: 1.6),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${data.latitude},${data.longitude}',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.map_outlined),
                      label: Text(l10n.seeOnMap),
                    ),
                    if (data.photos.length > 1) ...[
                      const SizedBox(height: 24),
                      Text(
                        l10n.photos,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: Responsive.scaled(context, 130),
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: data.photos.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) => SizedBox(
                            width: Responsive.cardWidth(context, 170),
                            child: AppNetworkImage(
                              url: data.photos[index].url,
                              borderRadius: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (data.ticketTypes.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      SectionHeader(title: l10n.entryPrices),
                      const SizedBox(height: 10),
                      ...data.ticketTypes.map(
                        (ticket) => _TicketTypeTile(ticket: ticket),
                      ),
                    ],
                    if (data.hotels.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      SectionHeader(title: l10n.nearbyHotels),
                      const SizedBox(height: 10),
                      ...data.hotels.map((hotel) => _HotelTile(hotel: hotel)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: data.ticketTypes.isEmpty
              ? null
              : _BookBar(site: data),
        );
      },
    );
  }
}

class _BookBar extends StatelessWidget {
  const _BookBar({required this.site});

  final SiteDetail site;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.entryPrices, style: theme.textTheme.bodySmall),
                Text(
                  site.priceFromNpr == null
                      ? l10n.bookTickets
                      : l10n.priceFrom(formatNumber(site.priceFromNpr)),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.purple,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () => context.push('/sites/${site.id}/book'),
            icon: const Icon(Icons.confirmation_number_outlined, size: 18),
            label: Text(l10n.bookNow),
          ),
        ],
      ),
    );
  }
}

class _TicketTypeTile extends StatelessWidget {
  const _TicketTypeTile({required this.ticket});

  final SiteTicketType ticket;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              color: AppColors.forest,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket.name, style: theme.textTheme.titleMedium),
                if (ticket.dailyCapacity != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.ticketCapacity(ticket.dailyCapacity!),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          Text(
            formatNpr(ticket.priceNpr),
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.purple,
            ),
          ),
        ],
      ),
    );
  }
}

class _HotelTile extends StatelessWidget {
  const _HotelTile({required this.hotel});

  final SiteHotel hotel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hotel.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (hotel.starGrade != null)
                Row(
                  children: List.generate(
                    hotel.starGrade!,
                    (_) => const Icon(
                      Icons.star,
                      size: 13,
                      color: AppColors.goldDeep,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (hotel.locallyOwned)
                InfoPill(
                  icon: Icons.handshake_outlined,
                  label: l10n.locallyOwned,
                  color: AppColors.forest,
                ),
              if (hotel.sponsored)
                InfoPill(
                  icon: Icons.campaign_outlined,
                  label: l10n.sponsored,
                  color: AppColors.purpleAccent,
                ),
              if (hotel.licenseVerified)
                InfoPill(
                  icon: Icons.verified_outlined,
                  label: l10n.licenseVerified,
                  color: AppColors.skyDeep,
                ),
            ],
          ),
          if (hotel.contact != null && hotel.contact!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(hotel.contact!, style: theme.textTheme.bodySmall),
          ],
          if (hotel.url != null && hotel.url!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(hotel.url!),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new, size: 15),
                label: Text(l10n.visitWebsite),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
