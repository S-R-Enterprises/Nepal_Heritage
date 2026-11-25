import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../progress/data/progress_data.dart';

/// Compact podium shown at the top of Hidden Gems.
///
/// It uses the same `/leaderboard` data as the passport screen, but keeps the
/// three top travelers visible without pushing the gem grid off small phones.
class GemsLeaderboardCard extends ConsumerWidget {
  const GemsLeaderboardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final board = ref.watch(leaderboardProvider('all'));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.creamLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.emoji_events_outlined,
                  color: AppColors.goldDeep,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.leaderboardTopTravelers,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.forest,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/progress'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.purple,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.leaderboardViewAll),
                ),
              ],
            ),
            const SizedBox(height: 10),
            board.when(
              loading: () => SizedBox(
                height: Responsive.scaled(context, 58),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.purple,
                    strokeWidth: 2,
                  ),
                ),
              ),
              error: (error, _) => Text(
                l10n.leaderboardUnavailable,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              data: (data) {
                if (!data.optedIn || data.entries.isEmpty) {
                  return Text(
                    l10n.leaderboardOptInHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  );
                }
                final top = data.entries.take(3).toList();
                return Row(
                  children: [
                    for (final entry in top) ...[
                      if (entry != top.first) const SizedBox(width: 8),
                      Expanded(child: _RankTile(entry: entry)),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RankTile extends StatelessWidget {
  const _RankTile({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final medal = switch (entry.rank) {
      1 => AppColors.gold,
      2 => const Color(0xFFB9C2CC),
      3 => const Color(0xFFC98752),
      _ => AppColors.outline,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: entry.isMe
            ? AppColors.gold.withValues(alpha: 0.18)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry.isMe ? AppColors.goldDeep : AppColors.outline,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: Responsive.isCompact(context) ? 11 : 13,
            backgroundColor: medal,
            child: Text(
              '${entry.rank}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.forest,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  formatNumber(entry.totalXp),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.muted,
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
