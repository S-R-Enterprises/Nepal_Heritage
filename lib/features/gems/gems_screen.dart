import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'application/providers.dart';
import 'data/gems_data.dart';
import 'data/queue_repository.dart';
import '../progress/data/progress_data.dart';
import '../progress/widgets/level_progress_card.dart';
import 'presentation/widgets/sync_status_chip.dart';
import 'widgets/gems_leaderboard_card.dart';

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
        floatingActionButton: Responsive.isCompact(context)
            ? FloatingActionButton(
                tooltip: l10n.gemCaptureTitle,
                onPressed: () => context.push('/gems/new'),
                backgroundColor: AppColors.purple,
                foregroundColor: AppColors.creamLight,
                child: const Icon(Icons.camera_alt_outlined),
              )
            : FloatingActionButton.extended(
                onPressed: () => context.push('/gems/new'),
                backgroundColor: AppColors.purple,
                foregroundColor: AppColors.creamLight,
                icon: const Icon(Icons.camera_alt_outlined),
                label: Text(l10n.gemCaptureTitle),
              ),
        body: Column(
          children: [
            const _GemProgressCard(),
            const Expanded(
              child: TabBarView(children: [_AllGemsTab(), _MyGemsTab()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hidden Gems hosts the level/XP summary; the discover tab adds an improved
/// compact leaderboard with a shortcut to the full passport leaderboard.
class _GemProgressCard extends ConsumerWidget {
  const _GemProgressCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(progressProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: progress.when(
        loading: () => SizedBox(
          height: Responsive.scaled(context, 170),
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.purple,
              strokeWidth: 2,
            ),
          ),
        ),
        error: (error, _) => _ProgressCardMessage(
          message: errorText(error, l10n),
          onRetry: () => ref.invalidate(progressProvider),
          retryLabel: l10n.retry,
        ),
        data: (data) => LevelProgressCard(data: data),
      ),
    );
  }
}

class _ProgressCardMessage extends StatelessWidget {
  const _ProgressCardMessage({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          TextButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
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

    return RefreshIndicator(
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
              onQueryChanged: (value) => setState(() => _query = value.trim()),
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
                            onPressed: () => context.push('/gems/submit'),
                            child: Text(l10n.submitGem),
                          )
                        : null,
                  ),
                );
              }
              return SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: width < 300 ? 1 : 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: width < 360 ? 0.68 : 0.72,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _GemGridCard(
                    gem: visible[index],
                    showDistance: _position != null,
                  ),
                  childCount: visible.length,
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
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
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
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

class _MyGemsTab extends ConsumerWidget {
  const _MyGemsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final submissions = ref.watch(localSubmissionsProvider);

    return submissions.when(
      loading: () => const LoadingState(),
      error: (error, _) => ErrorState(
        message: errorText(error, l10n),
        retryLabel: l10n.retry,
        onRetry: () => ref.invalidate(localSubmissionsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.landscape_outlined,
            title: l10n.noGems,
            body: l10n.submitGemBody,
            action: FilledButton(
              onPressed: () => context.push('/gems/new'),
              child: Text(l10n.gemCaptureTitle),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            final sync = await ref.read(syncServiceProvider.future);
            await sync.runOnce();
          },
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
            itemCount: items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => context.push('/gems/mine'),
                    icon: const Icon(Icons.open_in_full_outlined, size: 16),
                    label: Text(l10n.syncRefresh),
                  ),
                );
              }
              return _LocalSubmissionTile(submission: items[index - 1]);
            },
          ),
        );
      },
    );
  }
}

class _LocalSubmissionTile extends StatelessWidget {
  const _LocalSubmissionTile({required this.submission});

  final GemSubmission submission;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/gems/new/${submission.localUuid}/details'),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: Responsive.cardWidth(context, 64),
                height: Responsive.scaled(context, 72),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDeep,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.image_outlined, color: AppColors.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            submission.name ?? l10n.gemCaptureTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        SyncStatusChip(
                          status: submission.status,
                          serverStatus: submission.serverStatus,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${submission.lat.toStringAsFixed(4)}, '
                      '${submission.lng.toStringAsFixed(4)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
