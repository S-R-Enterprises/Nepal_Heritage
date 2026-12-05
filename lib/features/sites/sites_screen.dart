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
import 'data/sites_data.dart';

class SitesScreen extends ConsumerStatefulWidget {
  const SitesScreen({super.key});

  @override
  ConsumerState<SitesScreen> createState() => _SitesScreenState();
}

class _SitesScreenState extends ConsumerState<SitesScreen> {
  final _search = TextEditingController();
  String _query = '';
  bool _unescoOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sites = ref.watch(sitesProvider);
    final gutter = Responsive.gutter(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.heritageSites)),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                selected: _unescoOnly,
                label: Text(l10n.unesco),
                avatar: const Icon(Icons.verified_outlined, size: 16),
                selectedColor: AppColors.gold.withValues(alpha: 0.35),
                checkmarkColor: AppColors.forest,
                onSelected: (value) => setState(() => _unescoOnly = value),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: sites.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(sitesProvider),
              ),
              data: (items) {
                final filtered = items.where((site) {
                  final matchesQuery =
                      _query.isEmpty ||
                      site.name.toLowerCase().contains(_query.toLowerCase()) ||
                      (site.address ?? '').toLowerCase().contains(
                        _query.toLowerCase(),
                      );
                  return matchesQuery && (!_unescoOnly || site.unescoListed);
                }).toList();
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off,
                    title: l10n.noResults,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(sitesProvider);
                    await ref.read(sitesProvider.future);
                  },
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) =>
                        TapScale(child: _SiteListCard(site: filtered[index])),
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

class _SiteListCard extends StatelessWidget {
  const _SiteListCard({required this.site});

  final SiteSummary site;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Material(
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
                    height: Responsive.scaled(context, 150),
                    width: double.infinity,
                    borderRadius: 19,
                    placeholderIcon: Icons.account_balance_outlined,
                  ),
                  if (site.unescoListed)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'UNESCO',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.forest,
                            fontSize: 9,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      site.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            site.address ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              site.priceFromNpr == null
                                  ? l10n.bookingSoon
                                  : l10n.priceFrom(
                                      formatNpr(site.priceFromNpr),
                                    ),
                              maxLines: 1,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.purple,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      site.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                        height: 1.4,
                      ),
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
