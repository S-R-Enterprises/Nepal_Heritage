import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import '../progress/data/progress_data.dart';

class PassportScreen extends ConsumerStatefulWidget {
  const PassportScreen({super.key});

  @override
  ConsumerState<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends ConsumerState<PassportScreen> {
  // Kept here so scrolling the lazy list away from the leaderboard does not
  // discard the selected period.
  String _period = 'all';

  void _selectPeriod(String value) => setState(() => _period = value);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(progressProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.travelPassport)),
      body: progress.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(progressProvider),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(progressProvider);
            ref.invalidate(leaderboardProvider);
            await ref.read(progressProvider.future);
          },
          child: Builder(
            builder: (context) {
              // Stamps and XP events grow with usage; build visible rows only.
              final stampCount = data.stamps.isEmpty ? 1 : data.stamps.length;
              final xpCount = data.recentXp.isEmpty ? 1 : data.recentXp.length;
              const stampsStart = 6;
              final badgesGap = stampsStart + stampCount;
              final badgesHeader = badgesGap + 1;
              final badgesBody = badgesHeader + 2;
              final xpGap = badgesBody + 1;
              final xpHeader = xpGap + 1;
              final xpStart = xpHeader + 2;
              final leaderGap = xpStart + xpCount;
              final leaderHeader = leaderGap + 1;
              final leaderBody = leaderHeader + 2;

              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: Responsive.pagePadding(context, top: 8, bottom: 32),
                itemCount: leaderBody + 1,
                itemBuilder: (context, index) {
                  if (index == 0) return _LevelCard(data: data);
                  if (index == 1) return const SizedBox(height: 22);
                  if (index == 2) return _StatsGrid(data: data);
                  if (index == 3) return const SizedBox(height: 26);
                  if (index == 4) {
                    return SectionHeader(title: l10n.passportStamps);
                  }
                  if (index == 5) return const SizedBox(height: 10);

                  if (index < badgesGap) {
                    if (data.stamps.isEmpty) {
                      return _EmptyCard(
                        icon: Icons.approval_outlined,
                        text: l10n.noStamps,
                      );
                    }
                    return _StampTile(stamp: data.stamps[index - stampsStart]);
                  }
                  if (index == badgesGap) return const SizedBox(height: 26);
                  if (index == badgesHeader) {
                    return SectionHeader(title: l10n.myBadges);
                  }
                  if (index == badgesHeader + 1) {
                    return const SizedBox(height: 10);
                  }
                  if (index == badgesBody) {
                    if (data.badges.isEmpty) {
                      return _EmptyCard(
                        icon: Icons.workspace_premium_outlined,
                        text: l10n.noBadges,
                      );
                    }
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        const spacing = 10.0;
                        final columns = constraints.maxWidth < 300 ? 1 : 2;
                        final width =
                            (constraints.maxWidth - spacing * (columns - 1)) /
                            columns;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final badge in data.badges)
                              SizedBox(
                                width: width,
                                child: _BadgeTile(badge: badge),
                              ),
                          ],
                        );
                      },
                    );
                  }
                  if (index == xpGap) return const SizedBox(height: 26);
                  if (index == xpHeader) {
                    return SectionHeader(title: l10n.recentActivity);
                  }
                  if (index == xpHeader + 1) return const SizedBox(height: 10);

                  if (index < leaderGap) {
                    if (data.recentXp.isEmpty) {
                      return _EmptyCard(
                        icon: Icons.bolt_outlined,
                        text: l10n.noResults,
                      );
                    }
                    return _XpTile(event: data.recentXp[index - xpStart]);
                  }
                  if (index == leaderGap) return const SizedBox(height: 26);
                  if (index == leaderHeader) {
                    return SectionHeader(title: l10n.leaderboard);
                  }
                  if (index == leaderHeader + 1) {
                    return const SizedBox(height: 10);
                  }
                  return _LeaderboardSection(
                    data: data,
                    period: _period,
                    onPeriodChanged: _selectPeriod,
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final level = data.level;

    return Container(
      padding: EdgeInsets.all(Responsive.isCompact(context) ? 16 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.forest, Color(0xFF2E5730)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: Responsive.cardWidth(context, 54),
                height: Responsive.cardWidth(context, 54),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${level.levelNo}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.forest,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      level.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.creamLight,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.levelLine(level.levelNo, level.name),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.creamLight.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    l10n.xpLabel(data.totalXp),
                    maxLines: 1,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: level.progress,
              minHeight: 9,
              backgroundColor: AppColors.creamLight.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.xpProgress(
              level.xpIntoLevel,
              level.xpForNext ?? level.xpIntoLevel,
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.creamLight.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cards = [
      _StatCard(
        icon: Icons.login,
        value: '${data.stats.siteVisits}',
        label: l10n.statsVisits,
      ),
      _StatCard(
        icon: Icons.place_outlined,
        value: '${data.stats.sitesVisited}',
        label: l10n.statsSites,
      ),
      _StatCard(
        icon: Icons.hiking,
        value: '${data.stats.treksCompleted}',
        label: l10n.statsTreks,
      ),
      _StatCard(
        icon: Icons.workspace_premium_outlined,
        value: '${data.stats.badges}',
        label: l10n.statsBadges,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 340 ? 2 : 4;
        const spacing = 10.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.purple),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _StampTile extends StatelessWidget {
  const _StampTile({required this.stamp});

  final PassportStamp stamp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/sites/${stamp.siteId}'),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.approval, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stamp.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        formatDate(stamp.visitedAt, locale),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});

  final EarnedBadge badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gold, Color(0xFFF3D98C)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.workspace_premium, color: AppColors.forest),
          const SizedBox(height: 8),
          Text(
            badge.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            badge.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            formatShortDate(badge.earnedAt, locale),
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _XpTile extends StatelessWidget {
  const _XpTile({required this.event});

  final XpEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = event.type
        .split('_')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(
        backgroundColor: AppColors.creamDark,
        child: Icon(Icons.bolt, color: AppColors.goldDeep, size: 20),
      ),
      title: Text(label),
      trailing: Text(
        l10n.points(event.points),
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: AppColors.forest),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final String value;
  final bool selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(value),
    );
  }
}

class _LeaderboardSection extends ConsumerWidget {
  const _LeaderboardSection({
    required this.data,
    required this.period,
    required this.onPeriodChanged,
  });

  final ProgressData data;
  final String period;
  final ValueChanged<String> onPeriodChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!data.leaderboardOptIn) {
      return _EmptyCard(icon: Icons.visibility_off, text: l10n.notOptedIn);
    }

    final board = ref.watch(leaderboardProvider(period));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _PeriodChip(
              label: l10n.periodThisMonth,
              value: 'month',
              selected: period == 'month',
              onSelected: onPeriodChanged,
            ),
            _PeriodChip(
              label: l10n.periodSeason,
              value: 'season',
              selected: period == 'season',
              onSelected: onPeriodChanged,
            ),
            _PeriodChip(
              label: l10n.periodAllTime,
              value: 'all',
              selected: period == 'all',
              onSelected: onPeriodChanged,
            ),
          ],
        ),
        const SizedBox(height: 12),
        board.when(
          loading: () =>
              const Padding(padding: EdgeInsets.all(20), child: LoadingState()),
          error: (error, _) => _EmptyCard(
            icon: Icons.cloud_off_outlined,
            text: errorText(error, l10n),
          ),
          data: (leaderboard) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leaderboard.myRank != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 4),
                  child: Text(
                    l10n.leaderboardYourRank(leaderboard.myRank!),
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: AppColors.forest),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 4),
                  child: Text(
                    l10n.leaderboardUnranked,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              for (final entry in leaderboard.entries.take(10))
                _LeaderboardTile(entry: entry),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  const _LeaderboardTile({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: entry.isMe
            ? AppColors.gold.withValues(alpha: 0.22)
            : AppColors.creamLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry.isMe ? AppColors.goldDeep : AppColors.outline,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '#${entry.rank}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: entry.rank <= 3 ? AppColors.goldDeep : AppColors.muted,
              ),
            ),
          ),
          CircleAvatar(
            radius: 16,
            backgroundColor: entry.isMe
                ? AppColors.forest
                : AppColors.creamDark,
            child: Text(
              initialsOf(entry.name),
              style: theme.textTheme.labelMedium?.copyWith(
                color: entry.isMe ? AppColors.gold : AppColors.forest,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.isMe ? '${entry.name} (${l10n.yourRank})' : entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                l10n.xpLabel(entry.totalXp),
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.purple,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
