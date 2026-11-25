import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/progress_data.dart';

/// Compact level/XP summary shared by Home-style dashboards.
///
/// It opens the full travel passport so users can see the complete progress
/// breakdown and leaderboard from one tap.
class LevelProgressCard extends StatelessWidget {
  const LevelProgressCard({super.key, required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final level = data.level;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.push('/progress'),
        child: Ink(
          padding: const EdgeInsets.all(20),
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
                  const Icon(
                    Icons.military_tech,
                    color: AppColors.gold,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.levelLine(level.levelNo, level.name),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.creamLight,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      l10n.xpLabel(data.totalXp),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.forest,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: level.progress,
                  minHeight: 9,
                  backgroundColor: AppColors.creamLight.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.gold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.xpProgress(
                  level.xpIntoLevel,
                  level.xpForNext ?? level.xpIntoLevel,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.creamLight.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _MiniStat(
                    icon: Icons.place_outlined,
                    value: '${data.stats.sitesVisited}',
                    label: l10n.statsSites,
                  ),
                  _MiniStat(
                    icon: Icons.workspace_premium_outlined,
                    value: '${data.stats.badges}',
                    label: l10n.statsBadges,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.gold, size: 18),
        const SizedBox(width: 6),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: AppColors.creamLight,
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.creamLight.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }
}
