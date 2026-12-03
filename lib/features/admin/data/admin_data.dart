import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/convex_upload_client.dart';
import '../../../core/utils/json_utils.dart';

class AdminSummary {
  const AdminSummary({
    required this.pendingGems,
    required this.bookingsToday,
    required this.revenueTodayNpr,
    required this.operators,
    required this.refunds,
  });

  final int pendingGems;
  final int bookingsToday;
  final double revenueTodayNpr;
  final int operators;
  final int refunds;

  factory AdminSummary.fromJson(Map<String, dynamic> json) => AdminSummary(
    pendingGems: asInt(json['pendingGems']),
    bookingsToday: asInt(json['bookingsToday']),
    revenueTodayNpr: asDouble(json['revenueTodayNpr']),
    operators: asInt(json['operators']),
    refunds: asInt(json['refunds']),
  );
}

class AdminGem {
  const AdminGem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.status,
    required this.reviewNote,
    required this.createdAt,
    required this.photoUrls,
    required this.submittedBy,
    required this.submitterEmail,
    required this.flags,
    this.accuracyM,
    this.capturedAt,
    this.isMocked = false,
    this.isSacred = false,
    this.source,
    this.latitude,
    this.longitude,
    this.originalLatitude,
    this.originalLongitude,
    this.pinMovedM,
  });

  final int id;
  final String name;
  final String description;
  final String category;
  final String status;
  final String? reviewNote;
  final DateTime? createdAt;
  final List<String> photoUrls;
  final String submittedBy;
  final String submitterEmail;

  /// Capture evidence for the editor queue (suspicion flags from the API).
  final List<String> flags;
  final double? accuracyM;
  final DateTime? capturedAt;
  final bool isMocked;
  final bool isSacred;
  final String? source;
  final double? latitude;
  final double? longitude;
  final double? originalLatitude;
  final double? originalLongitude;
  final double? pinMovedM;

  String? get coverUrl => photoUrls.isEmpty ? null : photoUrls.first;

  factory AdminGem.fromJson(Map<String, dynamic> json) => AdminGem(
    id: asInt(json['id']),
    name: asString(json['name']),
    description: asString(json['description']),
    category: asString(json['category'], 'other'),
    status: asString(json['status'], 'pending'),
    reviewNote: asStringOrNull(json['reviewNote']),
    createdAt: asDate(json['createdAt']),
    photoUrls: asMapList(json['photos'])
        .map((photo) => asString(photo['url']))
        .where((url) => url.isNotEmpty)
        .toList(),
    submittedBy: asString(json['submittedBy']),
    submitterEmail: asString(json['submitterEmail']),
    flags:
        (json['flags'] as List?)
            ?.whereType<Object>()
            .map((flag) => flag.toString())
            .toList() ??
        const <String>[],
    accuracyM: asDoubleOrNull(json['accuracyM']),
    capturedAt: asDate(json['capturedAt']),
    isMocked: asBool(json['isMocked']),
    isSacred: asBool(json['isSacred']),
    source: json['source']?.toString(),
    latitude: asDoubleOrNull(json['latitude']),
    longitude: asDoubleOrNull(json['longitude']),
    originalLatitude: asDoubleOrNull(json['originalLatitude']),
    originalLongitude: asDoubleOrNull(json['originalLongitude']),
    pinMovedM: asDoubleOrNull(json['pinMovedM']),
  );
}

class AdminPayment {
  const AdminPayment({
    required this.id,
    required this.gateway,
    required this.status,
    required this.amountNpr,
  });

  final int id;
  final String gateway;
  final String status;
  final double amountNpr;

  factory AdminPayment.fromJson(Map<String, dynamic> json) => AdminPayment(
    id: asInt(json['id']),
    gateway: asString(json['gateway']),
    status: asString(json['status']),
    amountNpr: asDouble(json['amountNpr']),
  );
}

class AdminBooking {
  const AdminBooking({
    required this.id,
    required this.status,
    required this.visitDate,
    required this.totalNpr,
    required this.createdAt,
    required this.userName,
    required this.userEmail,
    required this.sites,
    required this.ticketCount,
    required this.usedTickets,
    required this.payments,
  });

  final int id;
  final String status;
  final DateTime? visitDate;
  final double totalNpr;
  final DateTime? createdAt;
  final String userName;
  final String userEmail;
  final List<String> sites;
  final int ticketCount;
  final int usedTickets;
  final List<AdminPayment> payments;

  factory AdminBooking.fromJson(Map<String, dynamic> json) {
    final user = asMap(json['user']);
    return AdminBooking(
      id: asInt(json['id']),
      status: asString(json['status'], 'pending'),
      visitDate: asDate(json['visitDate']),
      totalNpr: asDouble(json['totalNpr']),
      createdAt: asDate(json['createdAt']),
      userName: asString(user['name']),
      userEmail: asString(user['email']),
      sites: asList(json['sites']).map((site) => site.toString()).toList(),
      ticketCount: asInt(json['ticketCount']),
      usedTickets: asInt(json['usedTickets']),
      payments: asMapList(json['payments']).map(AdminPayment.fromJson).toList(),
    );
  }
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.nickname,
    required this.role,
    required this.totalXp,
    required this.levelNo,
  });

  final int id;
  final String name;
  final String email;
  final String? nickname;
  final String role;
  final int totalXp;
  final int levelNo;

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    id: asInt(json['id']),
    name: asString(json['name']),
    email: asString(json['email']),
    nickname: asStringOrNull(json['nickname']),
    role: asString(json['role'], 'traveler'),
    totalXp: asInt(json['totalXp']),
    levelNo: asInt(json['levelNo'], 1),
  );
}

class AdminHotel {
  const AdminHotel({
    required this.id,
    required this.name,
    required this.hotelType,
    required this.siteName,
    required this.licenseVerified,
    required this.locallyOwned,
    required this.sponsored,
    required this.contact,
  });

  final int id;
  final String name;
  final String hotelType;
  final String siteName;
  final bool licenseVerified;
  final bool locallyOwned;
  final bool sponsored;
  final String? contact;

  factory AdminHotel.fromJson(Map<String, dynamic> json) => AdminHotel(
    id: asInt(json['id']),
    name: asString(json['name']),
    hotelType: asString(json['hotelType']),
    siteName: asString(json['siteName']),
    licenseVerified: asBool(json['licenseVerified']),
    locallyOwned: asBool(json['locallyOwned']),
    sponsored: asBool(json['sponsored']),
    contact: asStringOrNull(json['contact']),
  );
}

class AdminEvent {
  const AdminEvent({
    required this.id,
    required this.name,
    required this.nameNe,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.nepaliDateText,
    required this.city,
    required this.verifiedBy,
    required this.active,
  });

  final int id;
  final String name;
  final String? nameNe;
  final String description;
  final DateTime? startDate;
  final DateTime? endDate;
  final String nepaliDateText;
  final String city;
  final String? verifiedBy;
  final bool active;

  factory AdminEvent.fromJson(Map<String, dynamic> json) => AdminEvent(
    id: asInt(json['id']),
    name: asString(json['name']),
    nameNe: asStringOrNull(json['nameNe']),
    description: asString(json['description']),
    startDate: asDate(json['startDate']),
    endDate: asDate(json['endDate']),
    nepaliDateText: asString(json['nepaliDateText']),
    city: asString(json['city']),
    verifiedBy: asStringOrNull(json['verifiedBy']),
    active: asBool(json['active'], true),
  );
}

class AdminSite {
  const AdminSite({
    required this.id,
    required this.name,
    required this.heritageType,
    required this.active,
    required this.photoUrls,
  });

  final int id;
  final String name;
  final String heritageType;
  final bool active;
  final List<String> photoUrls;

  String? get coverUrl => photoUrls.isEmpty ? null : photoUrls.first;

  factory AdminSite.fromJson(Map<String, dynamic> json) => AdminSite(
    id: asInt(json['id']),
    name: asString(json['nameNe'], asString(json['name'])),
    heritageType: asString(json['heritageType'], 'heritage'),
    active: asBool(json['active'], true),
    photoUrls: asMapList(json['photos'])
        .map((photo) => asString(photo['url']))
        .where((url) => url.isNotEmpty)
        .toList(),
  );
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.details,
    required this.createdAt,
    required this.actorName,
    required this.actorEmail,
  });

  final int id;
  final String action;
  final String targetType;
  final int targetId;
  final String details;
  final DateTime? createdAt;
  final String? actorName;
  final String? actorEmail;

  factory AuditEntry.fromJson(Map<String, dynamic> json) {
    final actor = asMap(json['actor']);
    final details = json['details'];
    return AuditEntry(
      id: asInt(json['id']),
      action: asString(json['action']),
      targetType: asString(json['targetType']),
      targetId: asInt(json['targetId']),
      details: details == null ? '' : details.toString(),
      createdAt: asDate(json['createdAt']),
      actorName: asStringOrNull(actor['name']),
      actorEmail: asStringOrNull(actor['email']),
    );
  }
}

class AdminGemFilter {
  const AdminGemFilter({this.status = 'pending', this.q = ''});

  final String status;
  final String q;

  Map<String, dynamic> toQuery() => {
    'status': status,
    'pageSize': 50,
    if (q.isNotEmpty) 'q': q,
  };

  @override
  bool operator ==(Object other) =>
      other is AdminGemFilter && other.status == status && other.q == q;

  @override
  int get hashCode => Object.hash(status, q);
}

class AdminBookingFilter {
  const AdminBookingFilter({this.status, this.q = ''});

  final String? status;
  final String q;

  Map<String, dynamic> toQuery() => {
    'pageSize': 50,
    if (status != null) 'status': status,
    if (q.isNotEmpty) 'q': q,
  };

  @override
  bool operator ==(Object other) =>
      other is AdminBookingFilter && other.status == status && other.q == q;

  @override
  int get hashCode => Object.hash(status, q);
}

class AdminUserFilter {
  const AdminUserFilter({this.role, this.q = ''});

  final String? role;
  final String q;

  Map<String, dynamic> toQuery() => {
    'pageSize': 50,
    if (role != null) 'role': role,
    if (q.isNotEmpty) 'q': q,
  };

  @override
  bool operator ==(Object other) =>
      other is AdminUserFilter && other.role == role && other.q == q;

  @override
  int get hashCode => Object.hash(role, q);
}

final adminSummaryProvider = FutureProvider.autoDispose<AdminSummary>((
  ref,
) async {
  final api = ref.watch(apiClientProvider);
  final response = asMap(await api.get('/admin/summary'));
  return AdminSummary.fromJson(asMap(response['data']));
});

final adminGemsProvider = FutureProvider.autoDispose
    .family<List<AdminGem>, AdminGemFilter>((ref, filter) async {
      final api = ref.watch(apiClientProvider);
      final response = asMap(
        await api.get('/admin/gems', query: filter.toQuery()),
      );
      return asMapList(response['data']).map(AdminGem.fromJson).toList();
    });

final adminBookingsProvider = FutureProvider.autoDispose
    .family<List<AdminBooking>, AdminBookingFilter>((ref, filter) async {
      final api = ref.watch(apiClientProvider);
      final response = asMap(
        await api.get('/admin/bookings', query: filter.toQuery()),
      );
      return asMapList(response['data']).map(AdminBooking.fromJson).toList();
    });

final adminUsersProvider = FutureProvider.autoDispose
    .family<List<AdminUser>, AdminUserFilter>((ref, filter) async {
      final api = ref.watch(apiClientProvider);
      final response = asMap(
        await api.get('/admin/users', query: filter.toQuery()),
      );
      return asMapList(response['data']).map(AdminUser.fromJson).toList();
    });

final adminHotelsProvider = FutureProvider.autoDispose
    .family<List<AdminHotel>, bool>((ref, unverifiedOnly) async {
      final api = ref.watch(apiClientProvider);
      final response = asMap(
        await api.get(
          '/admin/hotels',
          query: {'pageSize': 50, if (unverifiedOnly) 'verified': false},
        ),
      );
      return asMapList(response['data']).map(AdminHotel.fromJson).toList();
    });

final adminEventsProvider = FutureProvider.autoDispose<List<AdminEvent>>((
  ref,
) async {
  final api = ref.watch(apiClientProvider);
  final response = asMap(
    await api.get('/admin/events', query: {'pageSize': 50}),
  );
  return asMapList(response['data']).map(AdminEvent.fromJson).toList();
});

final adminSitesProvider = FutureProvider.autoDispose
    .family<List<AdminSite>, String>((ref, q) async {
      final api = ref.watch(apiClientProvider);
      final response = await api.get(
        '/admin/sites',
        query: {'pageSize': 50, if (q.isNotEmpty) 'q': q},
      );
      return asMapList(asMap(response)['data'])
          .map(AdminSite.fromJson)
          .toList();
    });

final adminAuditProvider = FutureProvider.autoDispose<List<AuditEntry>>((
  ref,
) async {
  final api = ref.watch(apiClientProvider);
  final response = asMap(
    await api.get('/admin/audit-logs', query: {'pageSize': 50}),
  );
  return asMapList(response['data']).map(AuditEntry.fromJson).toList();
});

class AdminRepository {
  AdminRepository(this._api, this._uploads);

  final ApiClient _api;
  final ConvexUploadClient _uploads;

  Future<AdminGem> reviewGem(
    int gemId, {
    required String decision,
    String? reviewNote,
    String? name,
    String? description,
    String? category,
    double? latitude,
    double? longitude,
    bool? isSacred,
    List<String>? clearFlags,
  }) async {
    final response = asMap(
      await _api.patch(
        '/admin/gems/$gemId',
        body: {
          'decision': decision,
          ?reviewNote: reviewNote.trim().isEmpty ? null : reviewNote,
          ?name: name.trim().isEmpty ? null : name,
          ?description: description,
          ?category: category.trim().isEmpty ? null : category,
          ?latitude: latitude,
          ?longitude: longitude,
          ?isSacred: isSacred,
          if (clearFlags != null && clearFlags.isNotEmpty)
            'clearFlags': clearFlags,
        },
      ),
    );
    return AdminGem.fromJson(asMap(asMap(response['data'])['gem']));
  }

  Future<AdminBooking> refundBooking(int bookingId, String reason) async {
    final response = asMap(
      await _api.post(
        '/admin/bookings/$bookingId/refund',
        body: {'reason': reason},
      ),
    );
    return AdminBooking.fromJson(asMap(response['data']));
  }

  Future<AdminUser> assignRole(int userId, String role) async {
    final response = asMap(
      await _api.patch('/admin/users/$userId/role', body: {'role': role}),
    );
    return AdminUser.fromJson(asMap(response['data']));
  }

  Future<AdminHotel> verifyHotel(int hotelId, bool verified) async {
    final response = asMap(
      await _api.patch(
        '/admin/hotels/$hotelId/verify',
        body: {'verified': verified},
      ),
    );
    return AdminHotel.fromJson(asMap(response['data']));
  }

  Future<AdminEvent> updateEvent(
    int eventId,
    Map<String, dynamic> changes,
  ) async {
    final response = asMap(
      await _api.patch('/admin/events/$eventId', body: changes),
    );
    return AdminEvent.fromJson(asMap(response['data']));
  }

  Future<String> uploadSitePhoto({
    required List<int> bytes,
    required String contentType,
  }) async {
    final result = await _uploads.uploadImage(
      bytes: bytes,
      contentType: contentType,
    );
    return result.url;
  }

  Future<AdminSite> replaceSitePhotos(int siteId, List<String> urls) async {
    final response = asMap(
      await _api.patch(
        '/admin/sites/$siteId/photos',
        body: {
          'photos': [
            for (var index = 0; index < urls.length; index++)
              {'url': urls[index], 'sortOrder': index},
          ],
        },
      ),
    );
    return AdminSite.fromJson(asMap(response['data']));
  }
}

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(
    ref.watch(apiClientProvider),
    ref.watch(convexUploadClientProvider),
  ),
);
