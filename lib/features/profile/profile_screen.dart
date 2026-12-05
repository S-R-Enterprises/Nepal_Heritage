import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/tap_scale.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/data/auth_controller.dart';
import '../gems/application/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;

    if (user == null) {
      return const Scaffold(body: LoadingState());
    }

    final compact = Responsive.isCompact(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profile),
        actions: [
          IconButton(
            tooltip: l10n.profileSettings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: Responsive.pagePadding(context, top: 12, bottom: 32),
        children: [
          Container(
            padding: EdgeInsets.all(compact ? 16 : 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.forest, AppColors.forestLight],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: compact ? 28 : 32,
                      backgroundColor: AppColors.gold,
                      child: Text(
                        initialsOf(user.displayName),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(color: AppColors.creamLight),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.creamLight.withValues(
                                    alpha: 0.75,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 8),
                          InfoPill(
                            icon: Icons.public,
                            label: user.countryCode,
                            color: AppColors.gold,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Divider(
                  color: AppColors.creamLight.withValues(alpha: 0.2),
                  height: 1,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _ProfileStat(
                        value: formatNumber(user.totalXp),
                        label: l10n.xpPoints,
                        icon: Icons.bolt,
                      ),
                    ),
                    Expanded(
                      child: _ProfileStat(
                        value: '${user.levelNo}',
                        label: l10n.yourProgress,
                        icon: Icons.military_tech_outlined,
                      ),
                    ),
                    Expanded(
                      child: _ProfileStat(
                        value: user.role,
                        label: l10n.memberRole,
                        icon: Icons.badge_outlined,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.explore_outlined,
                    label: l10n.travelPassport,
                    color: AppColors.purple,
                    onTap: () => context.push('/progress'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.diamond_outlined,
                    label: l10n.mySubmissions,
                    color: AppColors.goldDeep,
                    onTap: () => context.go('/gems'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.confirmation_number_outlined,
                    label: l10n.myTickets,
                    color: AppColors.skyDeep,
                    onTap: () => context.go('/tickets'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.people_outline,
                    label: l10n.friendsTitle,
                    color: AppColors.goldDeep,
                    onTap: () => context.push('/friends'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.chat_bubble_outline,
                    label: l10n.chatTitle,
                    color: AppColors.purpleAccent,
                    onTap: () => context.push('/chat'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.settings_outlined,
                    label: l10n.profileSettings,
                    color: AppColors.forest,
                    onTap: () => context.push('/settings'),
                  ),
                ),
              ],
            ),
          ),
          if (user.role == 'operator' || user.role == 'admin') ...[
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.qr_code_scanner,
                      label: l10n.scannerTitle,
                      color: AppColors.purpleAccent,
                      onTap: () => context.push('/scan'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: user.role == 'admin'
                        ? _QuickAction(
                            icon: Icons.admin_panel_settings_outlined,
                            label: l10n.adminConsole,
                            color: AppColors.forest,
                            onTap: () => context.push('/admin'),
                          )
                        : _QuickAction(
                            icon: Icons.storefront_outlined,
                            label: l10n.operatorSitesTitle,
                            color: AppColors.forest,
                            onTap: () => context.push('/operator'),
                          ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 26),
          Text(l10n.about, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 10),
          _MenuTile(
            icon: Icons.map_outlined,
            title: l10n.heritageSites,
            onTap: () => context.push('/sites'),
          ),
          _MenuTile(
            icon: Icons.hiking,
            title: l10n.trekkingRoutes,
            onTap: () => context.push('/treks'),
          ),
          _MenuTile(
            icon: Icons.celebration_outlined,
            title: l10n.festivals,
            onTap: () => context.go('/festivals'),
          ),
          const SizedBox(height: 26),
          OutlinedButton.icon(
            onPressed: () => _confirmSignOut(context, ref),
            icon: const Icon(Icons.logout),
            label: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);

    // Warn before signing out while gems are still queued on this device.
    // The rows stay scoped to this UID, so the next account cannot send them.
    var unsent = 0;
    final uid = ref.read(gemOwnerUidProvider);
    if (uid != null && uid.isNotEmpty) {
      try {
        final queue = await ref.read(queueRepositoryProvider.future);
        final rows = await queue.watchAll(uid).first;
        unsent = rows
            .where(
              (row) => const {
                'draft',
                'pending',
                'uploading',
                'failed',
              }.contains(row.status),
            )
            .length;
      } on Object {
        // If the local queue is unavailable, keep the normal sign-out dialog.
      }
    }

    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOut),
        content: Text(
          unsent > 0
              ? '${l10n.signOutConfirm}\n\n${l10n.signOutUnsentWarning(unsent)}'
              : l10n.signOutConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authControllerProvider.notifier).signOut();
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, color: AppColors.gold, size: 20),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.creamLight,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.creamLight.withValues(alpha: 0.6),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapScale(
      child: Material(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapScale(
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: AppColors.forest),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
        ),
      ),
    );
  }
}
