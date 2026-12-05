import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/tap_scale.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/data/events_data.dart';
import '../gems/data/gems_data.dart';
import '../notifications/data/notifications_data.dart';
import '../sites/data/sites_data.dart';
import '../treks/data/treks_data.dart';
import 'data/home_data.dart';

const List<LinearGradient> _cardGradients = <LinearGradient>[
  LinearGradient(colors: [Color(0xFF5B3A6E), AppColors.purple]),
  LinearGradient(colors: [AppColors.forest, AppColors.forestLight]),
  LinearGradient(colors: [Color(0xFF8B4A2B), Color(0xFFB86B3D)]),
];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final home = ref.watch(homeProvider);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = Responsive.gutter(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: home.when(
          loading: () => const LoadingState(),
          error: (error, _) => ErrorState(
            message: errorText(error, l10n),
            retryLabel: l10n.retry,
            onRetry: () => ref.invalidate(homeProvider),
          ),
          data: (data) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(homeProvider);
              await ref.read(homeProvider.future);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 0),
                  sliver: SliverToBoxAdapter(
                    child: _Header(userName: data.userName),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 18, gutter, 0),
                  sliver: SliverToBoxAdapter(child: const _SearchPill()),
                ),
                if (data.upcomingEvent != null) ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(gutter, 26, gutter, 0),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeader(
                        title: l10n.upcomingFestival,
                        actionLabel: l10n.seeAll,
                        onAction: () => context.go('/festivals'),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                    sliver: SliverToBoxAdapter(
                      child: TapScale(
                        child: _UpcomingCard(event: data.upcomingEvent!),
                      ),
                    ),
                  ),
                ],
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 26, gutter, 0),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: l10n.festivals,
                      actionLabel: l10n.seeAll,
                      onAction: () => context.go('/festivals'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: Responsive.scaled(context, 190),
                    child: data.festivals.isEmpty
                        ? Center(
                            child: Text(
                              l10n.noResults,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                            scrollDirection: Axis.horizontal,
                            itemCount: data.festivals.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) => TapScale(
                              child: _FestivalCard(
                                event: data.festivals[index],
                                index: index,
                              ),
                            ),
                          ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 26, gutter, 0),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: l10n.heritageSites,
                      actionLabel: l10n.seeAll,
                      onAction: () => context.push('/sites'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: Responsive.scaled(context, 232),
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                      scrollDirection: Axis.horizontal,
                      itemCount: data.sites.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, index) =>
                          TapScale(child: _SiteCard(site: data.sites[index])),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 26, gutter, 0),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: l10n.hiddenGems,
                      actionLabel: l10n.seeAll,
                      onAction: () => context.go('/gems'),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: width < 320 ? 1 : 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      // Artwork stays proportional; the extra room keeps the
                      // two text lines under it from clipping at large fonts.
                      mainAxisExtent: Responsive.gridExtent(
                        context,
                        availableWidth: width - gutter * 2,
                        columns: width < 320 ? 1 : 2,
                        aspectRatio: width < 360 ? 0.72 : 0.78,
                        textRoom: 40,
                      ),
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          TapScale(child: _GemCard(gem: data.gems[index])),
                      childCount: data.gems.length,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 26, gutter, 0),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: l10n.trekkingRoutes,
                      actionLabel: l10n.seeAll,
                      onAction: () => context.push('/treks'),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                  sliver: SliverList.separated(
                    itemCount: data.routes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        TapScale(child: _TrekTile(trek: data.routes[index])),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.userName});

  final String userName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final unread = ref.watch(unreadNotificationCountProvider);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.helloName(userName),
                  style: theme.textTheme.headlineLarge,
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tagline,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.goldDeep,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: l10n.notifications,
          onPressed: () => context.push('/notifications'),
          icon: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: AppColors.purple,
            textColor: AppColors.creamLight,
            label: Text(unread > 9 ? '9+' : '$unread'),
            child: const Icon(
              Icons.notifications_outlined,
              color: AppColors.forest,
            ),
          ),
        ),
        const SizedBox(width: 4),
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.go('/profile'),
          child: CircleAvatar(
            radius: Responsive.isCompact(context) ? 22 : 25,
            backgroundColor: AppColors.forest,
            child: Text(
              initialsOf(userName),
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.gold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/search'),
        child: Container(
          constraints: BoxConstraints(
            minHeight: Responsive.scaled(context, 54),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: AppColors.forest),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.searchHint,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.muted),
                ),
              ),
              const Icon(Icons.tune, color: AppColors.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.event});

  final HeritageEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.push('/events/${event.id}'),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.purple, Color(0xFF6A3C86)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -30,
                child: Icon(
                  Icons.celebration_outlined,
                  size: 180,
                  color: AppColors.creamLight.withValues(alpha: 0.06),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(
                  Responsive.isCompact(context) ? 16 : 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.creamLight.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.place_outlined,
                                  size: 13,
                                  color: AppColors.gold,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    event.city,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(color: AppColors.creamLight),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (event.verified)
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: VerifiedBadge(label: l10n.verified),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      event.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: AppColors.creamLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatDateRange(event.startDate, event.endDate, locale),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.gold,
                      ),
                    ),
                    if (event.nepaliDateText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        event.nepaliDateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.creamLight.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.forest,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      onPressed: () => context.push('/events/${event.id}'),
                      child: Text(l10n.planTrip),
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

class _FestivalCard extends StatelessWidget {
  const _FestivalCard({required this.event, required this.index});

  final HeritageEvent event;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return SizedBox(
      width: Responsive.cardWidth(context, 228),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/events/${event.id}'),
          child: Ink(
            decoration: BoxDecoration(
              gradient: _cardGradients[index % _cardGradients.length],
              borderRadius: BorderRadius.circular(20),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AppNetworkImage(
                      url: event.coverUrl,
                      borderRadius: 0,
                      placeholderIcon: Icons.celebration_outlined,
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            _cardGradients[index % _cardGradients.length]
                                .colors
                                .first
                                .withValues(alpha: 0.55),
                            Colors.black.withValues(alpha: 0.8),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.celebration_outlined,
                              color: AppColors.gold,
                              size: 24,
                            ),
                            const Spacer(),
                            if (event.verified)
                              VerifiedBadge(
                                label: l10n.verified,
                                compact: true,
                              ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          event.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppColors.creamLight,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatDateRange(
                            event.startDate,
                            event.endDate,
                            locale,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event.city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.creamLight.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SiteCard extends StatelessWidget {
  const _SiteCard({required this.site});

  final SiteSummary site;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return SizedBox(
      width: Responsive.cardWidth(context, 240),
      child: Material(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/sites/${site.id}'),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    AppNetworkImage(
                      url: site.photoUrl,
                      width: double.infinity,
                      height: Responsive.scaled(context, 122),
                      borderRadius: 19,
                    ),
                    if (site.unescoListed)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'UNESCO',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.forest,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        site.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 13,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              site.address ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        site.priceFromNpr == null
                            ? l10n.bookingSoon
                            : l10n.priceFrom(formatNumber(site.priceFromNpr)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.purple,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GemCard extends StatelessWidget {
  const _GemCard({required this.gem});

  final HiddenGem gem;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = AppColors.forCategory(gem.category);

    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/gems/${gem.id}'),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    AppNetworkImage(
                      url: gem.coverUrl,
                      width: double.infinity,
                      height: double.infinity,
                      borderRadius: 19,
                      placeholderIcon: Icons.diamond_outlined,
                    ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          gemCategoryLabel(gem.category, l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gem.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      gem.submittedBy,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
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

class _TrekTile extends StatelessWidget {
  const _TrekTile({required this.trek});

  final TrekSummary trek;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/treks/${trek.id}'),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: Responsive.cardWidth(context, 52),
                height: Responsive.cardWidth(context, 52),
                decoration: BoxDecoration(
                  gradient: AppColors.sunriseGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.hiking,
                  color: AppColors.forest,
                  size: Responsive.scaled(context, 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trek.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${trek.region} · ${l10n.daysCount(trek.durationDays)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.forest.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    difficultyLabel(trek.difficulty, l10n),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: AppColors.muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
