import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/notifications_data.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  Timer? _readTimer;
  bool _markedOnce = false;

  @override
  void dispose() {
    _readTimer?.cancel();
    super.dispose();
  }

  void _scheduleMarkAll() {
    if (_markedOnce) return;
    _markedOnce = true;
    // Let the traveller see what is new, then clear the badge.
    _readTimer = Timer(const Duration(milliseconds: 1200), _markAllRead);
  }

  void _markAllRead() {
    if (!mounted) return;
    final items = ref.read(notificationsFeedProvider).value;
    if (items == null || items.isEmpty) return;
    final readIds = ref.read(notificationReadControllerProvider);
    final hasUnreadServer = items.any(
      (item) => item.serverId != null && !readIds.contains(item.id),
    );
    ref.read(notificationReadControllerProvider.notifier).markAll(items);
    if (hasUnreadServer) {
      unawaited(
        ref.read(notificationsRepositoryProvider).markRead().catchError((_) {}),
      );
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(serverNotificationsProvider);
    // Wait for the best-effort server fetch so pull-to-refresh is honest.
    await ref.read(serverNotificationsProvider.future);
    ref.invalidate(notificationsFeedProvider);
    await ref.read(notificationsFeedProvider.future);
  }

  void _open(AppNotification item) {
    ref.read(notificationReadControllerProvider.notifier).markRead([item.id]);
    final serverId = item.serverId;
    if (serverId != null) {
      unawaited(
        ref
            .read(notificationsRepositoryProvider)
            .markRead(id: serverId)
            .catchError((_) {}),
      );
    }
    final route = item.route;
    if (route != null && route.isNotEmpty) {
      context.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final feed = ref.watch(notificationsFeedProvider);
    final readIds = ref.watch(notificationReadControllerProvider);

    ref.listen(notificationsFeedProvider, (_, next) {
      if (next.value?.isNotEmpty == true) _scheduleMarkAll();
    });
    if (feed.value?.isNotEmpty == true) _scheduleMarkAll();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications),
        actions: [
          IconButton(
            tooltip: l10n.markAllRead,
            onPressed: () {
              _readTimer?.cancel();
              _markAllRead();
            },
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: feed.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: l10n.noNotificationsBody,
          retryLabel: l10n.retry,
          onRetry: () {
            ref.invalidate(serverNotificationsProvider);
            ref.invalidate(notificationsFeedProvider);
          },
        ),
        data: (items) {
          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.sizeOf(context).height * 0.2),
                  EmptyState(
                    icon: Icons.notifications_none,
                    title: l10n.noNotifications,
                    body: l10n.noNotificationsBody,
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return _NotificationTile(
                  item: item,
                  unread: !readIds.contains(item.id),
                  title: notificationTitle(l10n, item),
                  body: notificationBody(l10n, item),
                  timeLabel: formatShortDate(item.createdAt, locale),
                  theme: theme,
                  onTap: () => _open(item),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

String notificationTitle(AppLocalizations l10n, AppNotification item) {
  final title = item.title;
  if (title != null && title.isNotEmpty) return title;
  switch (item.kind) {
    case AppNotificationKind.friendRequest:
      return l10n.friendRequestNotificationTitle;
    case AppNotificationKind.friendAccepted:
      return l10n.friendAcceptedNotificationTitle;
    case AppNotificationKind.festival:
      return l10n.upcomingFestivalNotificationTitle;
    case AppNotificationKind.gem:
      return l10n.newHiddenGemNotificationTitle;
    case AppNotificationKind.system:
      return l10n.appTitle;
  }
}

String notificationBody(AppLocalizations l10n, AppNotification item) {
  final body = item.body;
  if (body != null && body.isNotEmpty) return body;
  switch (item.kind) {
    case AppNotificationKind.friendRequest:
      return l10n.friendRequestNotificationBody(
        item.actorName ?? l10n.appTitle,
      );
    case AppNotificationKind.friendAccepted:
      return l10n.friendAcceptedNotificationBody(
        item.actorName ?? l10n.appTitle,
      );
    case AppNotificationKind.festival:
      return l10n.festivalNotificationBody(
        item.eventName ?? l10n.festivals,
        item.city ?? '',
      );
    case AppNotificationKind.gem:
      return l10n.newHiddenGemNotificationBody(item.gemName ?? l10n.hiddenGems);
    case AppNotificationKind.system:
      return '';
  }
}

IconData _iconFor(AppNotificationKind kind) {
  switch (kind) {
    case AppNotificationKind.friendRequest:
      return Icons.person_add_alt_1_outlined;
    case AppNotificationKind.friendAccepted:
      return Icons.handshake_outlined;
    case AppNotificationKind.festival:
      return Icons.celebration_outlined;
    case AppNotificationKind.gem:
      return Icons.diamond_outlined;
    case AppNotificationKind.system:
      return Icons.notifications_none;
  }
}

Color _colorFor(AppNotificationKind kind) {
  switch (kind) {
    case AppNotificationKind.friendRequest:
      return AppColors.skyDeep;
    case AppNotificationKind.friendAccepted:
      return AppColors.success;
    case AppNotificationKind.festival:
      return AppColors.goldDeep;
    case AppNotificationKind.gem:
      return AppColors.purple;
    case AppNotificationKind.system:
      return AppColors.muted;
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.unread,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.theme,
    required this.onTap,
  });

  final AppNotification item;
  final bool unread;
  final String title;
  final String body;
  final String timeLabel;
  final ThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(item.kind);
    return Material(
      color: unread ? color.withValues(alpha: 0.09) : AppColors.creamLight,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread ? color.withValues(alpha: 0.45) : AppColors.outline,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(_iconFor(item.kind), color: color, size: 21),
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
                            title,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(body, style: theme.textTheme.bodyMedium),
                    ],
                    const SizedBox(height: 5),
                    Text(timeLabel, style: theme.textTheme.bodySmall),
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
