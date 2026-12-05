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
import 'data/treks_data.dart';

const List<LinearGradient> _cardGradients = <LinearGradient>[
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.forest, AppColors.forestLight],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.purple, Color(0xFF6A3C86)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B4A2B), Color(0xFFB86B3D)],
  ),
];

class TreksScreen extends ConsumerStatefulWidget {
  const TreksScreen({super.key});

  @override
  ConsumerState<TreksScreen> createState() => _TreksScreenState();
}

class _TreksScreenState extends ConsumerState<TreksScreen> {
  String? _difficulty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final treks = ref.watch(treksProvider);
    final gutter = Responsive.gutter(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.trekkingRoutes)),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 8),
            child: Row(
              children: [
                _Filter(
                  label: l10n.all,
                  selected: _difficulty == null,
                  onSelected: () => setState(() => _difficulty = null),
                ),
                const SizedBox(width: 8),
                _Filter(
                  label: l10n.difficultyEasy,
                  selected: _difficulty == 'easy',
                  onSelected: () => setState(() => _difficulty = 'easy'),
                ),
                const SizedBox(width: 8),
                _Filter(
                  label: l10n.difficultyModerate,
                  selected: _difficulty == 'moderate',
                  onSelected: () => setState(() => _difficulty = 'moderate'),
                ),
                const SizedBox(width: 8),
                _Filter(
                  label: l10n.difficultyHard,
                  selected: _difficulty == 'hard',
                  onSelected: () => setState(() => _difficulty = 'hard'),
                ),
              ],
            ),
          ),
          Expanded(
            child: treks.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(treksProvider),
              ),
              data: (items) {
                final filtered = _difficulty == null
                    ? items
                    : items
                          .where((trek) => trek.difficulty == _difficulty)
                          .toList();
                if (filtered.isEmpty) {
                  return EmptyState(icon: Icons.hiking, title: l10n.noResults);
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(treksProvider);
                    await ref.read(treksProvider.future);
                  },
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => TapScale(
                      child: _TrekCard(trek: filtered[index], index: index),
                    ),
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

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.forest,
      checkmarkColor: AppColors.gold,
      labelStyle: TextStyle(
        color: selected ? AppColors.creamLight : AppColors.ink,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}

class _TrekCard extends StatelessWidget {
  const _TrekCard({required this.trek, required this.index});

  final TrekSummary trek;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/treks/${trek.id}'),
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
                    url: trek.coverUrl,
                    borderRadius: 0,
                    placeholderIcon: Icons.hiking,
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
                              .withValues(alpha: 0.5),
                          Colors.black.withValues(alpha: 0.82),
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
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.creamLight.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.hiking,
                              color: AppColors.gold,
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
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: AppColors.creamLight,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  trek.region,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.creamLight.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.creamLight.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              difficultyLabel(trek.difficulty, l10n),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.creamLight,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        trek.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.creamLight.withValues(alpha: 0.82),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule,
                            size: 14,
                            color: AppColors.gold,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.daysCount(trek.durationDays),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.gold,
                            ),
                          ),
                          if (trek.nearestSite != null) ...[
                            const SizedBox(width: 14),
                            const Icon(
                              Icons.place_outlined,
                              size: 14,
                              color: AppColors.gold,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                trek.nearestSite!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.creamLight.withValues(
                                    alpha: 0.75,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color: AppColors.gold,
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
      ),
    );
  }
}
