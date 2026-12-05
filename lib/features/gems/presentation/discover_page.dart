import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/tap_scale.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/gems_data.dart';
import '../widgets/gems_leaderboard_card.dart';

/// First page of the Gems pager. The camera is opened by swiping left, by the
/// app-bar camera icon, or by the corner camera button.
class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key, required this.onOpenCamera});

  final VoidCallback onOpenCamera;

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  String? _category;
  String _query = '';
  Position? _position;
  bool _locating = false;

  GemFilter get _filter => GemFilter(
    category: _category,
    lat: _position?.latitude,
    lng: _position?.longitude,
  );

  Future<void> _toggleNearMe() async {
    final l10n = AppLocalizations.of(context);
    if (_position != null) {
      setState(() => _position = null);
      return;
    }
    setState(() => _locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Location service unavailable');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission denied');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      if (!mounted) return;
      setState(() => _position = position);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.locationDenied)));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _handleMenuSelection(String value) {
    if (value == 'near') {
      _toggleNearMe();
      return;
    }
    setState(() {
      _category = value == 'all' ? null : value.replaceFirst('category:', '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = _filter;
    final gems = ref.watch(gemsProvider(filter));
    final width = MediaQuery.sizeOf(context).width;
    final gutter = Responsive.gutter(context);

    final page = Scaffold(
      appBar: AppBar(
        title: Text(l10n.hiddenGems),
        actions: [
          IconButton(
            tooltip: l10n.submitGem,
            onPressed: widget.onOpenCamera,
            icon: const Icon(Icons.add_a_photo_outlined),
          ),
        ],
      ),
      floatingActionButton: Responsive.isCompact(context)
          ? FloatingActionButton(
              tooltip: l10n.gemCaptureTitle,
              onPressed: widget.onOpenCamera,
              backgroundColor: AppColors.purple,
              foregroundColor: AppColors.creamLight,
              child: const Icon(Icons.camera_alt_outlined),
            )
          : FloatingActionButton.extended(
              onPressed: widget.onOpenCamera,
              backgroundColor: AppColors.purple,
              foregroundColor: AppColors.creamLight,
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(l10n.gemCaptureTitle),
            ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(gemsProvider(filter));
          await ref.read(gemsProvider(filter).future);
        },
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: GemsLeaderboardCard()),
            SliverToBoxAdapter(
              child: _GemSearchBar(
                query: _query,
                category: _category,
                nearMe: _position != null,
                locating: _locating,
                onQueryChanged: (value) =>
                    setState(() => _query = value.trim()),
                onMenuSelected: _handleMenuSelection,
              ),
            ),
            gems.when(
              loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: LoadingState(),
              ),
              error: (error, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(
                  message: errorText(error, l10n),
                  retryLabel: l10n.retry,
                  onRetry: () => ref.invalidate(gemsProvider(filter)),
                ),
              ),
              data: (items) {
                final term = _query.toLowerCase();
                final visible = term.isEmpty
                    ? items
                    : items.where((gem) {
                        return gem.name.toLowerCase().contains(term) ||
                            gem.description.toLowerCase().contains(term) ||
                            gem.submittedBy.toLowerCase().contains(term) ||
                            gemCategoryLabel(
                              gem.category,
                              l10n,
                            ).toLowerCase().contains(term);
                      }).toList();
                if (visible.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.diamond_outlined,
                      title: _query.isEmpty ? l10n.noGems : l10n.noResults,
                      body: _query.isEmpty ? l10n.submitGemBody : null,
                      action: _query.isEmpty
                          ? FilledButton(
                              onPressed: widget.onOpenCamera,
                              child: Text(l10n.gemCaptureTitle),
                            )
                          : null,
                    ),
                  );
                }
                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 0),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: width < 300 ? 1 : 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: Responsive.gridExtent(
                        context,
                        availableWidth: width - gutter * 2,
                        columns: width < 300 ? 1 : 2,
                        aspectRatio: width < 360 ? 0.68 : 0.72,
                        textRoom: 44,
                      ),
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => TapScale(
                        child: _GemGridCard(
                          gem: visible[index],
                          showDistance: _position != null,
                        ),
                      ),
                      childCount: visible.length,
                    ),
                  ),
                );
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
    return page;
  }
}

class _GemSearchBar extends StatelessWidget {
  const _GemSearchBar({
    required this.query,
    required this.category,
    required this.nearMe,
    required this.locating,
    required this.onQueryChanged,
    required this.onMenuSelected,
  });

  final String query;
  final String? category;
  final bool nearMe;
  final bool locating;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onMenuSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Responsive.gutter(context),
        12,
        Responsive.gutter(context),
        4,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.gemSearchHint,
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        tooltip: l10n.clear,
                        onPressed: () => onQueryChanged(''),
                      ),
                filled: true,
                fillColor: AppColors.creamLight,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: l10n.gemFilters,
            icon: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.creamLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.outline),
              ),
              child: const Icon(Icons.tune, color: AppColors.forest, size: 20),
            ),
            onSelected: onMenuSelected,
            itemBuilder: (context) => [
              _menuItem(
                value: 'all',
                label: l10n.all,
                checked: category == null && !nearMe,
              ),
              const PopupMenuDivider(),
              _menuItem(
                value: 'category:viewpoint',
                label: l10n.categoryViewpoint,
                checked: category == 'viewpoint',
              ),
              _menuItem(
                value: 'category:temple',
                label: l10n.categoryTemple,
                checked: category == 'temple',
              ),
              _menuItem(
                value: 'category:eatery',
                label: l10n.categoryEatery,
                checked: category == 'eatery',
              ),
              _menuItem(
                value: 'category:trail',
                label: l10n.categoryTrail,
                checked: category == 'trail',
              ),
              _menuItem(
                value: 'category:other',
                label: l10n.categoryOther,
                checked: category == 'other',
              ),
              const PopupMenuDivider(),
              _menuItem(
                value: 'near',
                label: locating ? '${l10n.nearMe}…' : l10n.nearMe,
                checked: nearMe,
              ),
            ],
          ),
        ],
      ),
    );
  }

  CheckedPopupMenuItem<String> _menuItem({
    required String value,
    required String label,
    required bool checked,
  }) {
    return CheckedPopupMenuItem<String>(
      value: value,
      checked: checked,
      child: Text(label),
    );
  }
}

class _GemGridCard extends StatelessWidget {
  const _GemGridCard({required this.gem, required this.showDistance});

  final HiddenGem gem;
  final bool showDistance;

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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            gem.submittedBy,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        if (showDistance && gem.distanceKm != null)
                          Flexible(
                            child: Text(
                              l10n.distanceAway(
                                gem.distanceKm!.toStringAsFixed(1),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.purple,
                              ),
                            ),
                          ),
                      ],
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
