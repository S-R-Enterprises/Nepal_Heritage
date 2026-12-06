import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/cacheable_future.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/data/auth_controller.dart';
import '../../events/data/events_data.dart';
import '../../gems/data/gems_data.dart';
import '../../progress/data/progress_data.dart';
import '../../sites/data/sites_data.dart';
import '../../treks/data/treks_data.dart';

class HomeProgress {
  const HomeProgress({
    required this.totalXp,
    required this.levelNo,
    required this.levelName,
    required this.xpIntoLevel,
    required this.xpForNext,
    required this.sitesVisited,
    required this.badges,
  });

  final int totalXp;
  final int levelNo;
  final String levelName;
  final int xpIntoLevel;
  final int? xpForNext;
  final int sitesVisited;
  final int badges;

  double get ratio {
    final target = xpForNext;
    if (target == null || target <= 0) return 1;
    return (xpIntoLevel / target).clamp(0, 1);
  }

  factory HomeProgress.fromJson(Map<String, dynamic> json) => HomeProgress(
    totalXp: asInt(json['totalXp']),
    levelNo: asInt(json['levelNo'], 1),
    levelName: asString(json['levelName'], 'Traveller'),
    xpIntoLevel: asInt(json['xpIntoLevel']),
    xpForNext: asIntOrNull(json['xpForNext']),
    sitesVisited: asInt(json['sitesVisited']),
    badges: asInt(json['badges']),
  );
}

class HomeData {
  const HomeData({
    required this.userName,
    required this.progress,
    required this.upcomingEvent,
    required this.festivals,
    required this.sites,
    required this.routes,
    required this.gems,
    required this.leaderboardTop,
    required this.myRank,
    required this.myXp,
  });

  final String userName;
  final HomeProgress progress;
  final HeritageEvent? upcomingEvent;
  final List<HeritageEvent> festivals;
  final List<SiteSummary> sites;
  final List<TrekSummary> routes;
  final List<HiddenGem> gems;
  final List<LeaderboardEntry> leaderboardTop;
  final int? myRank;
  final int myXp;

  factory HomeData.fromJson(Map<String, dynamic> json) {
    final user = asMap(json['user']);
    final leaderboard = asMap(json['leaderboard']);
    final me = asMap(leaderboard['me']);
    final upcoming = json['upcomingEvent'];
    return HomeData(
      userName: asString(user['nickname'] ?? user['name'], 'Traveller'),
      progress: HomeProgress.fromJson(asMap(json['progress'])),
      upcomingEvent: upcoming is Map
          ? HeritageEvent.fromJson(asMap(upcoming))
          : null,
      festivals: asMapList(json['festivals'])
          .map(HeritageEvent.fromJson)
          .toList(),
      sites: asMapList(json['sites']).map(SiteSummary.fromJson).toList(),
      routes: asMapList(json['routes']).map(TrekSummary.fromJson).toList(),
      gems: asMapList(json['gems']).map(HiddenGem.fromJson).toList(),
      leaderboardTop: asMapList(leaderboard['top'])
          .map(LeaderboardEntry.fromJson)
          .toList(),
      myRank: asIntOrNull(me['rank']),
      myXp: asInt(me['totalXp']),
    );
  }
}

final homeProvider = FutureProvider.autoDispose<HomeData>((ref) {
  return cacheOnSuccess(ref, () async {
    final user = ref.watch(authControllerProvider).value;
    final api = ref.watch(apiClientProvider);
    final response = await api.get('/home');
    final data = asMap(asMap(response)['data']);

    // /home only returns festivals that are still running or ahead. When a
    // deployed database only has past festival dates, its festival carousel
    // would be empty. Prefer the upcoming list, then fall back to all events
    // so older databases still show something.
    if (asMapList(data['festivals']).isEmpty) {
      try {
        var events = asMapList(
          asMap(
            await api.get(
              '/events',
              query: {'when': 'upcoming', 'pageSize': 4},
            ),
          )['data'],
        );
        if (events.isEmpty) {
          events = asMapList(
            asMap(
              await api.get('/events', query: {'when': 'all', 'pageSize': 4}),
            )['data'],
          );
        }
        data['festivals'] = events;

        if (data['upcomingEvent'] == null) {
          final now = DateTime.now();
          final startOfToday = DateTime(now.year, now.month, now.day);
          for (final event in events) {
            final start = asDate(event['startDate']);
            final end = asDate(event['endDate']) ?? start;
            if (start != null && end != null && !end.isBefore(startOfToday)) {
              data['upcomingEvent'] = event;
              break;
            }
          }
        }
      } catch (_) {
        // A failed festival fallback must not take down the rest of Home.
      }
    }

    if (user != null &&
        asString(data['user'] is Map ? asMap(data['user'])['name'] : null)
            .isEmpty) {
      data['user'] = {
        'id': user.id,
        'name': user.name,
        'nickname': user.nickname,
        'countryCode': user.countryCode,
      };
    }
    return HomeData.fromJson(data);
  });
});
