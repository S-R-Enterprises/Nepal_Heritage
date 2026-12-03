import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json_utils.dart';

class OperatorTicketType {
  const OperatorTicketType({
    required this.id,
    required this.name,
    required this.category,
    required this.priceNpr,
    required this.dailyCapacity,
    required this.active,
  });

  final int id;
  final String name;
  final String category;
  final double priceNpr;
  final int? dailyCapacity;
  final bool active;

  factory OperatorTicketType.fromJson(Map<String, dynamic> json) =>
      OperatorTicketType(
        id: asInt(json['id']),
        name: asString(json['name']),
        category: asString(json['category'], 'foreign'),
        priceNpr: asDouble(json['priceNpr']),
        dailyCapacity: asIntOrNull(json['dailyCapacity']),
        active: asBool(json['active'], true),
      );
}

class OperatorSite {
  const OperatorSite({
    required this.id,
    required this.name,
    required this.nameNe,
    required this.description,
    required this.descriptionNe,
    required this.address,
    required this.heritageType,
    required this.unescoListed,
    required this.active,
    required this.photoUrl,
    required this.visitsToday,
    required this.visitsTotal,
    required this.ticketTypes,
  });

  final int id;
  final String name;
  final String? nameNe;
  final String description;
  final String? descriptionNe;
  final String? address;
  final String heritageType;
  final bool unescoListed;
  final bool active;
  final String? photoUrl;
  final int visitsToday;
  final int visitsTotal;
  final List<OperatorTicketType> ticketTypes;

  factory OperatorSite.fromJson(Map<String, dynamic> json) => OperatorSite(
    id: asInt(json['id']),
    name: asString(json['name']),
    nameNe: asStringOrNull(json['nameNe']),
    description: asString(json['description']),
    descriptionNe: asStringOrNull(json['descriptionNe']),
    address: asStringOrNull(json['address']),
    heritageType: asString(json['heritageType'], 'heritage'),
    unescoListed: asBool(json['unescoListed']),
    active: asBool(json['active'], true),
    photoUrl: asStringOrNull(json['photoUrl']),
    visitsToday: asInt(json['visitsToday']),
    visitsTotal: asInt(json['visitsTotal']),
    ticketTypes: asMapList(json['ticketTypes'])
        .map(OperatorTicketType.fromJson)
        .toList(),
  );
}

class OperatorScan {
  const OperatorScan({
    required this.ticketId,
    required this.usedAt,
    required this.visitorName,
    required this.siteId,
    required this.siteName,
    required this.siteNameNe,
    required this.ticketTypeName,
    required this.scannedByName,
  });

  final int ticketId;
  final DateTime? usedAt;
  final String visitorName;
  final int siteId;
  final String siteName;
  final String? siteNameNe;
  final String ticketTypeName;
  final String? scannedByName;

  factory OperatorScan.fromJson(Map<String, dynamic> json) => OperatorScan(
    ticketId: asInt(json['ticketId']),
    usedAt: asDate(json['usedAt']),
    visitorName: asString(json['visitorName'], 'Visitor'),
    siteId: asInt(json['siteId']),
    siteName: asString(json['siteName']),
    siteNameNe: asStringOrNull(json['siteNameNe']),
    ticketTypeName: asString(json['ticketTypeName']),
    scannedByName: asStringOrNull(json['scannedByName']),
  );
}

final operatorSitesProvider = FutureProvider.autoDispose<List<OperatorSite>>((
  ref,
) async {
  final api = ref.watch(apiClientProvider);
  final response = asMap(await api.get('/operator/sites'));
  return asMapList(response['data']).map(OperatorSite.fromJson).toList();
});

final operatorScansProvider = FutureProvider.autoDispose
    .family<List<OperatorScan>, int?>((ref, siteId) async {
      final api = ref.watch(apiClientProvider);
      final response = asMap(
        await api.get(
          '/operator/scans',
          query: {'pageSize': 50, 'siteId': ?siteId},
        ),
      );
      return asMapList(response['data']).map(OperatorScan.fromJson).toList();
    });

class OperatorRepository {
  OperatorRepository(this._api);

  final ApiClient _api;

  Future<OperatorSite> updateSite(
    int siteId,
    Map<String, dynamic> changes,
  ) async {
    final response = asMap(
      await _api.patch('/operator/sites/$siteId', body: changes),
    );
    return OperatorSite.fromJson(asMap(response['data']));
  }

  Future<OperatorTicketType> createTicketType(
    int siteId,
    Map<String, dynamic> values,
  ) async {
    final response = asMap(
      await _api.post('/operator/sites/$siteId/ticket-types', body: values),
    );
    return OperatorTicketType.fromJson(asMap(response['data']));
  }

  Future<OperatorTicketType> updateTicketType(
    int ticketTypeId,
    Map<String, dynamic> changes,
  ) async {
    final response = asMap(
      await _api.patch('/operator/ticket-types/$ticketTypeId', body: changes),
    );
    return OperatorTicketType.fromJson(asMap(response['data']));
  }
}

final operatorRepositoryProvider = Provider<OperatorRepository>(
  (ref) => OperatorRepository(ref.watch(apiClientProvider)),
);
