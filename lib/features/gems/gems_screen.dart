import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/gems_data.dart';

class GemsScreen extends ConsumerWidget {
  const GemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.hiddenGems),
          actions: [
            IconButton(
              tooltip: l10n.submitGem,
              onPressed: () => context.push('/gems/submit'),
              icon: const Icon(Icons.add_a_photo_outlined),
            ),
          ],
          bottom: TabBar(
            indicatorColor: AppColors.purple,
            labelColor: AppColors.purple,
            unselectedLabelColor: AppColors.muted,
            tabs: [
              Tab(text: l10n.discover),
              Tab(text: l10n.mySubmissions),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/gems/submit'),
          backgroundColor: AppColors.purple,
          foregroundColor: AppColors.creamLight,
          icon: const Icon(Icons.diamond_outlined),
          label: Text(l10n.submitGem),
        ),
        body: const TabBarView(children: [_AllGemsTab(), _MyGemsTab()]),
      ),
    );
  }
}

class _AllGemsTab extends ConsumerStatefulWidget {
  const _AllGemsTab();

  @override
  ConsumerState<_AllGemsTab> createState() => _AllGemsTabState();
}

class _AllGemsTabState extends ConsumerState<_AllGemsTab> {
  String? _category;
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.locationDenied)),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = _filter;
    final gems = ref.watch(gemsProvider(filter));

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            children: [
              _GemFilterChip(
                label: l10n.all,
                selected: _category == null,
                onTap: () => setState(() => _category = null),
              ),
              const SizedBox(width: 6),
              _GemFilterChip(
                label: l10n.categoryViewpoint,
                selected: _category == 'viewpoint',
                onTap: () => setState(() => _category = 'viewpoint'),
              ),
              const SizedBox(width: 6),
              _GemFilterChip(
                label: l10n.categoryTemple,
                selected: _category == 'temple',
                onTap: () => setState(() => _category = 'temple'),
              ),
              const SizedBox(width: 6),
              _GemFilterChip(
                label: l10n.categoryEatery,
                selected: _category == 'eatery',
                onTap: () => setState(() => _category = 'eatery'),
              ),
              const SizedBox(width: 6),
              _GemFilterChip(
                label: l10n.categoryTrail,
                selected: _category == 'trail',
                onTap: () => setState(() => _category = 'trail'),
              ),
              const SizedBox(width: 6),
              _GemFilterChip(
                label: l10n.categoryOther,
                selected: _category == 'other',
                onTap: () => setState(() => _category = 'other'),
              ),
              const SizedBox(width: 6),
              _GemFilterChip(
                label: l10n.nearMe,
                selected: _position != null,
                busy: _locating,
                icon: Icons.my_location,
                onTap: _toggleNearMe,
              ),
            ],
          ),
        ),
        Expanded(
          child: gems.when(
            loading: () => const LoadingState(),
            error: (error, _) => ErrorState(
              message: errorText(error, l10n),
              retryLabel: l10n.retry,
              onRetry: () => ref.invalidate(gemsProvider(filter)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return EmptyState(
                  icon: Icons.diamond_outlined,
                  title: l10n.noGems,
                  body: l10n.submitGemBody,
                  action: FilledButton(
                    onPressed: () => context.push('/gems/submit'),
                    child: Text(l10n.submitGem),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(gemsProvider(filter));
                  await ref.read(gemsProvider(filter).future);
                },
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) => _GemGridCard(
                    gem: items[index],
                    showDistance: _position != null,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _GemFilterChip extends StatelessWidget {
  const _GemFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.busy = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: icon == null,
      avatar: icon == null
          ? null
          : busy
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(icon, size: 16),
      selectedColor: AppColors.forest,
      checkmarkColor: AppColors.gold,
      labelStyle: TextStyle(
        color: selected ? AppColors.creamLight : AppColors.ink,
      ),
      onSelected: busy ? null : (_) => onTap(),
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
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.white,
                            fontSize: 9,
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
                          Text(
                            l10n.distanceAway(
                              gem.distanceKm!.toStringAsFixed(1),
                            ),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.purple,
                              fontSize: 9,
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

class _MyGemsTab extends ConsumerWidget {
  const _MyGemsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final gems = ref.watch(myGemsProvider);

    return gems.when(
      loading: () => const LoadingState(),
      error: (error, _) => ErrorState(
        message: errorText(error, l10n),
        retryLabel: l10n.retry,
        onRetry: () => ref.invalidate(myGemsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.landscape_outlined,
            title: l10n.noGems,
            body: l10n.submitGemBody,
            action: FilledButton(
              onPressed: () => context.push('/gems/submit'),
              child: Text(l10n.submitGem),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myGemsProvider);
            await ref.read(myGemsProvider.future);
          },
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _GemTile(gem: items[index], showStatus: true),
          ),
        );
      },
    );
  }
}

class _GemTile extends StatelessWidget {
  const _GemTile({required this.gem, this.showStatus = false});

  final HiddenGem gem;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final categoryColor = AppColors.forCategory(gem.category);

    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/gems/${gem.id}'),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppNetworkImage(
                url: gem.coverUrl,
                width: 94,
                height: 104,
                borderRadius: 14,
                placeholderIcon: Icons.landscape_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              gem.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          if (showStatus)
                            _StatusChip(
                              status: gem.status,
                              label: gemStatusLabel(gem.status, l10n),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        gem.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: categoryColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              gemCategoryLabel(gem.category, l10n),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: categoryColor,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              gem.submittedBy,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.muted,
                            size: 20,
                          ),
                        ],
                      ),
                    ],
                  ),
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
  const _StatusChip({required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'approved' => AppColors.forest,
      'rejected' => AppColors.danger,
      'needs_changes' => AppColors.goldDeep,
      _ => AppColors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: color, fontSize: 9),
      ),
    );
  }
}

String gemStatusLabel(String status, AppLocalizations l10n) {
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
