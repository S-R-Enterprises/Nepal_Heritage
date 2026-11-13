import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json_utils.dart';

class ScannedTicket {
  const ScannedTicket({
    required this.id,
    required this.status,
    required this.validForDate,
    required this.usedAt,
    required this.visitorName,
    required this.siteName,
    required this.ticketTypeName,
  });

  final int id;
  final String status;
  final DateTime? validForDate;
  final DateTime? usedAt;
  final String visitorName;
  final String siteName;
  final String ticketTypeName;

  factory ScannedTicket.fromJson(Map<String, dynamic> json) {
    final site = asMap(json['site']);
    return ScannedTicket(
      id: asInt(json['id']),
      status: asString(json['status']),
      validForDate: asDate(json['validForDate']),
      usedAt: asDate(json['usedAt']),
      visitorName: asString(json['visitorName'], 'Visitor'),
      siteName: asString(site['name']),
      ticketTypeName: asString(json['ticketTypeName']),
    );
  }
}

class ScanXp {
  const ScanXp({
    required this.awarded,
    required this.points,
    required this.totalXp,
    required this.levelNo,
    required this.levelUpName,
    required this.badgeNames,
  });

  final bool awarded;
  final int points;
  final int totalXp;
  final int levelNo;
  final String? levelUpName;
  final List<String> badgeNames;

  factory ScanXp.fromJson(Map<String, dynamic> json) {
    final levelUp = asMap(json['levelUp']);
    return ScanXp(
      awarded: asBool(json['awarded']),
      points: asInt(json['points']),
      totalXp: asInt(json['totalXp']),
      levelNo: asInt(json['levelNo'], 1),
      levelUpName: asStringOrNull(levelUp['name']),
      badgeNames: asMapList(json['badges'])
          .map((badge) => asString(badge['name']))
          .where((name) => name.isNotEmpty)
          .toList(),
    );
  }
}

class ScanOutcome {
  const ScanOutcome({
    required this.result,
    required this.message,
    required this.ticket,
    required this.xp,
  });

  /// valid, invalid, already_used, wrong_site, expired, not_yet_valid,
  /// cancelled or not_paid.
  final String result;
  final String message;
  final ScannedTicket? ticket;
  final ScanXp? xp;

  bool get isValid => result == 'valid';

  factory ScanOutcome.fromJson(Map<String, dynamic> json) {
    final ticket = asMap(json['ticket']);
    final xp = asMap(json['xp']);
    return ScanOutcome(
      result: asString(json['result'], 'invalid'),
      message: asString(json['message']),
      ticket: ticket.isEmpty ? null : ScannedTicket.fromJson(ticket),
      xp: xp.isEmpty ? null : ScanXp.fromJson(xp),
    );
  }
}

class ScanRepository {
  ScanRepository(this._api);

  final ApiClient _api;

  Future<ScanOutcome> scan(String qrToken) async {
    final response = await _api.post(
      '/tickets/scan',
      body: {'qrToken': qrToken},
    );
    return ScanOutcome.fromJson(asMap(asMap(response)['data']));
  }
}

final scanRepositoryProvider = Provider<ScanRepository>(
  (ref) => ScanRepository(ref.watch(apiClientProvider)),
);
