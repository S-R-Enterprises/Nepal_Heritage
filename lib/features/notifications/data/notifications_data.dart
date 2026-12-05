import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/cacheable_future.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/utils/json_utils.dart';
import '../../home/data/home_data.dart';
import '../../social/data/social_data.dart';

enum AppNotificationKind {
  friendRequest,
  friendAccepted,
  festival,
  gem,
  system,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.serverId,
    this.title,
    this.body,
    this.route,
    this.requestId,
    this.actorName,
    this.eventName,
    this.city,
    this.gemName,
  });

  final String id;
  final AppNotificationKind kind;
  final DateTime createdAt;

  /// Numeric id of the persisted server notification, when there is one.
  final int? serverId;

  /// Server-provided copy (already localized by the backend).
  final String? title;
  final String? body;

  final String? route;
  final int? requestId;
  final String? actorName;
  final String? eventName;
  final String? city;
  final String? gemName;

  factory AppNotification.fromServer(Map<String, dynamic> json) {
    final data = asMap(json['data']);
    final requestId = asIntOrNull(data['requestId']);
    return AppNotification(
      id: 'server-${asInt(json['id'])}',
      serverId: asIntOrNull(json['id']),
      kind: _kindFromType(asString(json['type'], 'system')),
      title: asStringOrNull(json['title']),
      body: asStringOrNull(json['body']),
      route: asStringOrNull(json['route']),
      requestId: requestId,
      createdAt: asDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  static AppNotificationKind _kindFromType(String type) {
    switch (type) {
      case 'friend_request':
        return AppNotificationKind.friendRequest;
      case 'friend_accepted':
        return AppNotificationKind.friendAccepted;
      case 'festival':
        return AppNotificationKind.festival;
      case 'gem_approved':
        return AppNotificationKind.gem;
      default:
        return AppNotificationKind.system;
    }
  }
}

class NotificationsSnapshot {
  const NotificationsSnapshot({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;

  static const empty = NotificationsSnapshot(items: [], unreadCount: 0);
}

class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;

  Future<NotificationsSnapshot> list() async {
    final response = asMap(await _api.get('/notifications'));
    final items = asMapList(response['items'])
        .map(AppNotification.fromServer)
        .toList();
    final unread = asIntOrNull(response['unreadCount']);
    return NotificationsSnapshot(
      items: items,
      unreadCount: unread ?? items.length,
    );
  }

  Future<void> markRead({int? id}) async {
    await _api.post(
      '/notifications/read',
      body: id == null ? const <String, dynamic>{} : {'id': id},
    );
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(apiClientProvider)),
);

/// Persisted notifications. Deployments without the endpoint fall back to the
/// derived feed below, so the bell still works before the backend is updated.
final serverNotificationsProvider =
    FutureProvider.autoDispose<NotificationsSnapshot>((ref) async {
      try {
        return await cacheOnSuccess(ref, () async {
          return ref.watch(notificationsRepositoryProvider).list();
        });
      } on Object {
        return NotificationsSnapshot.empty;
      }
    });

/// Friend requests, the next festival and the latest hidden gem are available
/// from endpoints that already exist, which keeps the feed useful on the
/// current deployment.
final derivedNotificationsProvider = Provider.autoDispose<List<AppNotification>>((
  ref,
) {
  final items = <AppNotification>[];
  final friends = ref.watch(friendsProvider).value;
  if (friends != null) {
    for (final request in friends.requests) {
      if (request.direction != 'incoming' || request.status != 'pending') {
        continue;
      }
      items.add(
        AppNotification(
          id: 'friend-request-${request.id}',
          kind: AppNotificationKind.friendRequest,
          createdAt: request.createdAt ?? DateTime.now(),
          route: '/friends',
          requestId: request.id,
          actorName: request.user.displayName,
        ),
      );
    }
  }

  final home = ref.watch(homeProvider).value;
  var upcoming = home?.upcomingEvent;
  if (upcoming == null) {
    // /home can return a festival carousel without an `upcomingEvent` (for
    // example when the deployed seed dates are in the past). Fall back to the
    // next future festival, then to the first listed one, so the feed still
    // surfaces something useful.
    final festivals = home?.festivals;
    if (festivals != null && festivals.isNotEmpty) {
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day);
      for (final event in festivals) {
        final start = event.startDate;
        if (start == null || !start.isBefore(startOfToday)) {
          upcoming = event;
          break;
        }
      }
      upcoming ??= festivals.first;
    }
  }
  if (upcoming != null) {
    items.add(
      AppNotification(
        id: 'festival-${upcoming.id}-${upcoming.startDate?.millisecondsSinceEpoch ?? 0}',
        kind: AppNotificationKind.festival,
        // Keep the upcoming festival near the top without outranking a
        // freshly received friend request.
        createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
        route: '/events/${upcoming.id}',
        eventName: upcoming.name,
        city: upcoming.city,
      ),
    );
  }

  final gem = home?.gems.isNotEmpty == true ? home!.gems.first : null;
  if (gem != null) {
    items.add(
      AppNotification(
        id: 'gem-${gem.id}',
        kind: AppNotificationKind.gem,
        createdAt: DateTime.now().subtract(const Duration(minutes: 3)),
        route: '/gems/${gem.id}',
        gemName: gem.name,
      ),
    );
  }
  return items;
});

/// Merges persisted notifications with the derived feed and de-duplicates the
/// friend requests that the backend also stores.
final notificationsFeedProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) async {
      final server = ref.watch(serverNotificationsProvider).value;
      final derived = ref.watch(derivedNotificationsProvider);
      final serverRequests = <int>{
        for (final item in server?.items ?? const <AppNotification>[])
          if (item.requestId != null) item.requestId!,
      };
      final items = <AppNotification>[
        ...?server?.items,
        for (final item in derived)
          if (item.requestId == null ||
              !serverRequests.contains(item.requestId))
            item,
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });

class NotificationReadController extends Notifier<Set<String>> {
  static const _key = 'notification_read_ids';
  static const _maxStored = 400;

  @override
  Set<String> build() {
    final stored =
        ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [];
    return stored.toSet();
  }

  bool isRead(String id) => state.contains(id);

  Future<void> markRead(Iterable<String> ids) async {
    final next = <String>{...state, ...ids};
    final capped = next.length > _maxStored
        ? next.skip(next.length - _maxStored).toSet()
        : next;
    state = capped;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_key, capped.toList());
  }

  Future<void> markAll(List<AppNotification> items) =>
      markRead(items.map((item) => item.id));
}

final notificationReadControllerProvider =
    NotifierProvider<NotificationReadController, Set<String>>(
      NotificationReadController.new,
    );

final unreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  final items = ref.watch(notificationsFeedProvider).value ?? const [];
  final readIds = ref.watch(notificationReadControllerProvider);
  return items.where((item) => !readIds.contains(item.id)).length;
});
