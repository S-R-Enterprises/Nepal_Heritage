import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/cacheable_future.dart';
import '../../../core/utils/json_utils.dart';

class LevelInfo {
  const LevelInfo({
    required this.levelNo,
    required this.name,
    required this.xpRequired,
    required this.nextLevelNo,
    required this.nextLevelName,
    required this.nextXpRequired,
    required this.xpIntoLevel,
    required this.xpForNext,
  });

  final int levelNo;
  final String name;
  final int xpRequired;
  final int? nextLevelNo;
  final String? nextLevelName;
  final int? nextXpRequired;
  final int xpIntoLevel;
  final int? xpForNext;

  double get progress {
    final target = xpForNext;
    if (target == null || target <= 0) return 1;
    return (xpIntoLevel / target).clamp(0, 1);
  }

  factory LevelInfo.fromJson(Map<String, dynamic> json) {
    final next = asMap(json['next']);
    return LevelInfo(
      levelNo: asInt(json['levelNo'], 1),
      name: asString(json['name'], 'Traveller'),
      xpRequired: asInt(json['xpRequired']),
      nextLevelNo: asIntOrNull(next['levelNo']),
      nextLevelName: asStringOrNull(next['name']),
      nextXpRequired: asIntOrNull(next['xpRequired']),
      xpIntoLevel: asInt(json['xpIntoLevel']),
      xpForNext: asIntOrNull(json['xpForNext']),
    );
  }
}

class ProgressStats {
  const ProgressStats({
    required this.siteVisits,
    required this.sitesVisited,
    required this.eventCheckins,
    required this.treksCompleted,
    required this.badges,
  });

  final int siteVisits;
  final int sitesVisited;
  final int eventCheckins;
  final int treksCompleted;
  final int badges;

  factory ProgressStats.fromJson(Map<String, dynamic> json) => ProgressStats(
    siteVisits: asInt(json['siteVisits']),
    sitesVisited: asInt(json['sitesVisited']),
    eventCheckins: asInt(json['eventCheckins']),
    treksCompleted: asInt(json['treksCompleted']),
    badges: asInt(json['badges']),
  );
}

class PassportStamp {
  const PassportStamp({
    required this.siteId,
    required this.name,
    required this.visitedAt,
  });

  final int siteId;
  final String name;
  final DateTime? visitedAt;

  factory PassportStamp.fromJson(Map<String, dynamic> json) => PassportStamp(
    siteId: asInt(json['siteId']),
    name: asString(json['name']),
    visitedAt: asDate(json['visitedAt']),
  );
}

class EarnedBadge {
  const EarnedBadge({
    required this.code,
    required this.name,
    required this.description,
    required this.earnedAt,
  });

  final String code;
  final String name;
  final String description;
  final DateTime? earnedAt;

  factory EarnedBadge.fromJson(Map<String, dynamic> json) => EarnedBadge(
    code: asString(json['code']),
    name: asString(json['name']),
    description: asString(json['description']),
    earnedAt: asDate(json['earnedAt']),
  );
}

class XpEvent {
  const XpEvent({required this.id, required this.type, required this.points});

  final int id;
  final String type;
  final int points;

  factory XpEvent.fromJson(Map<String, dynamic> json) => XpEvent(
    id: asInt(json['id']),
    type: asString(json['type']),
    points: asInt(json['points']),
  );
}

class ProgressData {
  const ProgressData({
    required this.totalXp,
    required this.level,
    required this.stats,
    required this.stamps,
    required this.badges,
    required this.recentXp,
    required this.leaderboardOptIn,
  });

  final int totalXp;
  final LevelInfo level;
  final ProgressStats stats;
  final List<PassportStamp> stamps;
  final List<EarnedBadge> badges;
  final List<XpEvent> recentXp;
  final bool leaderboardOptIn;

  factory ProgressData.fromJson(Map<String, dynamic> json) {
    final user = asMap(json['user']);
    return ProgressData(
      totalXp: asInt(user['totalXp']),
      level: LevelInfo.fromJson(asMap(json['level'])),
      stats: ProgressStats.fromJson(asMap(json['stats'])),
      stamps: asMapList(json['stamps']).map(PassportStamp.fromJson).toList(),
      badges: asMapList(json['badges']).map(EarnedBadge.fromJson).toList(),
      recentXp: asMapList(json['recentXp']).map(XpEvent.fromJson).toList(),
      leaderboardOptIn: asBool(user['leaderboardOptIn']),
    );
  }
}

final progressProvider = FutureProvider.autoDispose<ProgressData>((ref) {
  return cacheOnSuccess(ref, () async {
    final api = ref.watch(apiClientProvider);
    final response = await api.get('/me/progress');
    return ProgressData.fromJson(asMap(asMap(response)['data']));
  });
});

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.totalXp,
    required this.levelNo,
    required this.isMe,
  });

  final int rank;
  final String name;
  final int totalXp;
  final int levelNo;
  final bool isMe;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardEntry(
        rank: asInt(json['rank']),
        name: asString(json['name'], 'Traveller'),
        totalXp: asInt(json['totalXp']),
        levelNo: asInt(json['levelNo'], 1),
        isMe: asBool(json['isMe']),
      );
}

class LeaderboardData {
  const LeaderboardData({
    required this.entries,
    required this.myRank,
    required this.myXp,
    required this.optedIn,
  });

  final List<LeaderboardEntry> entries;
  final int? myRank;
  final int myXp;
  final bool optedIn;

  factory LeaderboardData.fromJson(Map<String, dynamic> json) {
    final me = asMap(json['me']);
    return LeaderboardData(
      entries: asMapList(json['data']).map(LeaderboardEntry.fromJson).toList(),
      myRank: asIntOrNull(me['rank']),
      myXp: asInt(me['totalXp']),
      optedIn: asBool(me['optedIn']),
    );
  }
}

final leaderboardProvider = FutureProvider.autoDispose
    .family<LeaderboardData, String>((ref, period) {
      return cacheOnSuccess(ref, () async {
        final api = ref.watch(apiClientProvider);
        final response = await api.get(
          '/leaderboard',
          query: {'period': period, 'scope': 'global'},
        );
        return LeaderboardData.fromJson(asMap(response));
      });
    });
