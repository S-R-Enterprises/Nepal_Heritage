import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/cacheable_future.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/utils/json_utils.dart';

// ---------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------

class BookingSiteRef {
  const BookingSiteRef({
    required this.id,
    required this.name,
    required this.nameNe,
    required this.photoUrl,
    required this.latitude,
    required this.longitude,
  });

  final int id;
  final String name;
  final String? nameNe;
  final String? photoUrl;
  final double latitude;
  final double longitude;

  factory BookingSiteRef.fromJson(Map<String, dynamic> json) => BookingSiteRef(
    id: asInt(json['id']),
    name: asString(json['name']),
    nameNe: asStringOrNull(json['nameNe']),
    photoUrl: asStringOrNull(json['photoUrl']),
    latitude: asDouble(json['latitude']),
    longitude: asDouble(json['longitude']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'nameNe': nameNe,
    'photoUrl': photoUrl,
    'latitude': latitude,
    'longitude': longitude,
  };
}

class BookingTicket {
  const BookingTicket({
    required this.id,
    required this.status,
    required this.validForDate,
    required this.usedAt,
  });

  final int id;
  final String status;
  final DateTime? validForDate;
  final DateTime? usedAt;

  factory BookingTicket.fromJson(Map<String, dynamic> json) => BookingTicket(
    id: asInt(json['id']),
    status: asString(json['status'], 'valid'),
    validForDate: _asDateOnly(json['validForDate']),
    usedAt: _asDateOnly(json['usedAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'validForDate': _dateToJson(validForDate),
    'usedAt': _dateToJson(usedAt),
  };
}

class BookingItem {
  const BookingItem({
    required this.id,
    required this.ticketTypeId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unitPriceNpr,
    required this.lineTotalNpr,
    required this.tickets,
  });

  final int id;
  final int ticketTypeId;
  final String name;
  final String category;
  final int quantity;
  final int unitPriceNpr;
  final int lineTotalNpr;
  final List<BookingTicket> tickets;

  factory BookingItem.fromJson(Map<String, dynamic> json) => BookingItem(
    id: asInt(json['id']),
    ticketTypeId: asInt(json['ticketTypeId']),
    name: asString(json['name']),
    category: asString(json['category'], 'foreign'),
    quantity: asInt(json['quantity']),
    unitPriceNpr: asInt(json['unitPriceNpr']),
    lineTotalNpr: asInt(json['lineTotalNpr']),
    tickets: asMapList(json['tickets']).map(BookingTicket.fromJson).toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'ticketTypeId': ticketTypeId,
    'name': name,
    'category': category,
    'quantity': quantity,
    'unitPriceNpr': unitPriceNpr,
    'lineTotalNpr': lineTotalNpr,
    'tickets': tickets.map((ticket) => ticket.toJson()).toList(),
  };
}

class BookingPayment {
  const BookingPayment({
    required this.id,
    required this.gateway,
    required this.status,
    required this.amountNpr,
    required this.gatewayTxnId,
    required this.createdAt,
  });

  final int id;
  final String gateway;
  final String status;
  final int amountNpr;
  final String? gatewayTxnId;
  final DateTime? createdAt;

  factory BookingPayment.fromJson(Map<String, dynamic> json) => BookingPayment(
    id: asInt(json['id']),
    gateway: asString(json['gateway']),
    status: asString(json['status']),
    amountNpr: asInt(json['amountNpr']),
    gatewayTxnId: asStringOrNull(json['gatewayTxnId']),
    createdAt: asDate(json['createdAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'gateway': gateway,
    'status': status,
    'amountNpr': amountNpr,
    'gatewayTxnId': gatewayTxnId,
    'createdAt': _dateToJson(createdAt),
  };
}

class Booking {
  const Booking({
    required this.id,
    required this.status,
    required this.visitDate,
    required this.totalNpr,
    required this.holdExpiresAt,
    required this.createdAt,
    required this.site,
    required this.items,
    required this.payments,
  });

  final int id;
  final String status;
  final DateTime? visitDate;
  final int totalNpr;
  final DateTime? holdExpiresAt;
  final DateTime? createdAt;
  final BookingSiteRef? site;
  final List<BookingItem> items;
  final List<BookingPayment> payments;

  bool get isPending => status == 'pending';
  bool get isPaid => status == 'paid';
  bool get isCancellable => isPending;

  bool get isHoldActive =>
      isPending &&
      holdExpiresAt != null &&
      holdExpiresAt!.isAfter(DateTime.now());

  int get ticketCount => items.fold(0, (sum, item) => sum + item.quantity);
  List<BookingTicket> get tickets =>
      items.expand((item) => item.tickets).toList();
  int get validTicketCount =>
      tickets.where((ticket) => ticket.status == 'valid').length;

  PaymentRecord? get latestInitiatedPayment {
    for (final payment in payments) {
      if (payment.status == 'initiated') {
        return PaymentRecord(
          id: payment.id,
          bookingId: id,
          gateway: payment.gateway,
          status: payment.status,
          amountNpr: payment.amountNpr,
          gatewayTxnId: payment.gatewayTxnId,
          createdAt: payment.createdAt,
        );
      }
    }
    return null;
  }

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: asInt(json['id']),
    status: asString(json['status'], 'pending'),
    visitDate: _asDateOnly(json['visitDate']),
    totalNpr: asInt(json['totalNpr']),
    holdExpiresAt: asDate(json['holdExpiresAt']),
    createdAt: asDate(json['createdAt']),
    site: json['site'] == null
        ? null
        : BookingSiteRef.fromJson(asMap(json['site'])),
    items: asMapList(json['items']).map(BookingItem.fromJson).toList(),
    payments: asMapList(json['payments']).map(BookingPayment.fromJson).toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'visitDate': _dateToJson(visitDate),
    'totalNpr': totalNpr,
    'holdExpiresAt': _dateToJson(holdExpiresAt),
    'createdAt': _dateToJson(createdAt),
    'site': site?.toJson(),
    'items': items.map((item) => item.toJson()).toList(),
    'payments': payments.map((payment) => payment.toJson()).toList(),
  };
}

class BookingPage {
  const BookingPage({
    required this.bookings,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  final List<Booking> bookings;
  final int page;
  final int pageSize;
  final int total;
}

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.bookingId,
    required this.gateway,
    required this.status,
    required this.amountNpr,
    required this.gatewayTxnId,
    required this.createdAt,
  });

  final int id;
  final int bookingId;
  final String gateway;
  final String status;
  final int amountNpr;
  final String? gatewayTxnId;
  final DateTime? createdAt;

  factory PaymentRecord.fromJson(Map<String, dynamic> json) => PaymentRecord(
    id: asInt(json['id']),
    bookingId: asInt(json['bookingId']),
    gateway: asString(json['gateway']),
    status: asString(json['status']),
    amountNpr: asInt(json['amountNpr']),
    gatewayTxnId: asStringOrNull(json['gatewayTxnId']),
    createdAt: asDate(json['createdAt']),
  );
}

class PaymentInitiation {
  const PaymentInitiation({
    required this.payment,
    required this.checkoutUrl,
    required this.mock,
    required this.reused,
  });

  final PaymentRecord payment;
  final String? checkoutUrl;
  final bool mock;
  final bool reused;
}

class PaymentConfig {
  const PaymentConfig({
    required this.paymentsMode,
    required this.esewaMode,
    required this.defaultFlow,
  });

  final String paymentsMode;
  final String esewaMode;
  final String defaultFlow;

  bool get isEsewaTest => esewaMode == 'test';

  factory PaymentConfig.fromJson(Map<String, dynamic> json) => PaymentConfig(
    paymentsMode: asString(json['paymentsMode'], 'live'),
    esewaMode: asString(json['esewaMode'], 'test'),
    defaultFlow: asString(json['defaultFlow'], 'intent'),
  );
}

class TicketSite {
  const TicketSite({
    required this.id,
    required this.name,
    required this.nameNe,
    required this.address,
    required this.photoUrl,
    required this.latitude,
    required this.longitude,
  });

  final int id;
  final String name;
  final String? nameNe;
  final String? address;
  final String? photoUrl;
  final double latitude;
  final double longitude;

  factory TicketSite.fromJson(Map<String, dynamic> json) => TicketSite(
    id: asInt(json['id']),
    name: asString(json['name']),
    nameNe: asStringOrNull(json['nameNe']),
    address: asStringOrNull(json['address']),
    photoUrl: asStringOrNull(json['photoUrl']),
    latitude: asDouble(json['latitude']),
    longitude: asDouble(json['longitude']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'nameNe': nameNe,
    'address': address,
    'photoUrl': photoUrl,
    'latitude': latitude,
    'longitude': longitude,
  };
}

class TicketDetail {
  const TicketDetail({
    required this.id,
    required this.qrToken,
    required this.qrPayload,
    required this.status,
    required this.validForDate,
    required this.usedAt,
    required this.ticketTypeName,
    required this.bookingId,
    required this.bookingStatus,
    required this.visitDate,
    required this.site,
    this.cachedAt,
  });

  final int id;
  final String qrToken;
  final String qrPayload;
  final String status;
  final DateTime? validForDate;
  final DateTime? usedAt;
  final String ticketTypeName;
  final int bookingId;
  final String bookingStatus;
  final DateTime? visitDate;
  final TicketSite? site;

  /// Set only when this ticket came from the offline cache.
  final DateTime? cachedAt;

  bool get isOffline => cachedAt != null;

  TicketDetail withCachedAt(DateTime value) => TicketDetail(
    id: id,
    qrToken: qrToken,
    qrPayload: qrPayload,
    status: status,
    validForDate: validForDate,
    usedAt: usedAt,
    ticketTypeName: ticketTypeName,
    bookingId: bookingId,
    bookingStatus: bookingStatus,
    visitDate: visitDate,
    site: site,
    cachedAt: value,
  );

  factory TicketDetail.fromJson(Map<String, dynamic> json) => TicketDetail(
    id: asInt(json['id']),
    qrToken: asString(json['qrToken']),
    qrPayload: asString(json['qrPayload']),
    status: asString(json['status'], 'valid'),
    validForDate: _asDateOnly(json['validForDate']),
    usedAt: _asDateOnly(json['usedAt']),
    ticketTypeName: asString(json['ticketTypeName']),
    bookingId: asInt(json['bookingId']),
    bookingStatus: asString(json['bookingStatus'], 'paid'),
    visitDate: _asDateOnly(json['visitDate']),
    site: json['site'] == null
        ? null
        : TicketSite.fromJson(asMap(json['site'])),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'qrToken': qrToken,
    'qrPayload': qrPayload,
    'status': status,
    'validForDate': _dateToJson(validForDate),
    'usedAt': _dateToJson(usedAt),
    'ticketTypeName': ticketTypeName,
    'bookingId': bookingId,
    'bookingStatus': bookingStatus,
    'visitDate': _dateToJson(visitDate),
    'site': site?.toJson(),
  };
}

class CachedBookings {
  const CachedBookings({required this.bookings, required this.savedAt});

  final List<Booking> bookings;
  final DateTime? savedAt;
}

class BookingsSnapshot {
  const BookingsSnapshot({required this.bookings, this.cachedAt});

  final List<Booking> bookings;
  final DateTime? cachedAt;

  bool get isOffline => cachedAt != null;
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

const _saarcCountries = {'AF', 'BD', 'BT', 'IN', 'LK', 'MV', 'PK'};

String ticketCategoryForCountry(String countryCode) {
  final code = countryCode.toUpperCase();
  if (code == 'NP') return 'nepali';
  if (_saarcCountries.contains(code)) return 'saarc';
  return 'foreign';
}

String formatApiDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-$month-$day';
}

String newIdempotencyKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return '${DateTime.now().microsecondsSinceEpoch}-${buffer.toString()}';
}

DateTime? _asDateOnly(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  if (text.length >= 10) {
    final date = DateTime.tryParse(text.substring(0, 10));
    if (date != null) return DateTime(date.year, date.month, date.day);
  }
  return DateTime.tryParse(text)?.toLocal();
}

String? _dateToJson(DateTime? value) => value?.toIso8601String();

bool _isOfflineError(Object error) {
  if (error is ApiException) {
    return error.isNetwork ||
        (error.statusCode != null && error.statusCode! >= 500);
  }
  return false;
}

// ---------------------------------------------------------------------------
// Local cache
// ---------------------------------------------------------------------------

class BookingsLocalStore {
  BookingsLocalStore(this._prefs);

  final SharedPreferences _prefs;

  static const _bookingsKey = 'bookings_cache_v1';
  static const _ticketPrefix = 'ticket_cache_v1_';

  Future<void> saveBookings(List<Booking> bookings) async {
    final payload = {
      'savedAt': DateTime.now().toIso8601String(),
      'items': bookings.map((booking) => booking.toJson()).toList(),
    };
    await _prefs.setString(_bookingsKey, jsonEncode(payload));
  }

  CachedBookings? readBookings() {
    final raw = _prefs.getString(_bookingsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final payload = asMap(jsonDecode(raw));
      return CachedBookings(
        bookings: asMapList(payload['items']).map(Booking.fromJson).toList(),
        savedAt: asDate(payload['savedAt']),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTicket(TicketDetail ticket) async {
    await _prefs.setString(
      '$_ticketPrefix${ticket.id}',
      jsonEncode(ticket.toJson()),
    );
  }

  TicketDetail? readTicket(int id) {
    final raw = _prefs.getString('$_ticketPrefix$id');
    if (raw == null || raw.isEmpty) return null;
    try {
      return TicketDetail.fromJson(asMap(jsonDecode(raw)));
    } catch (_) {
      return null;
    }
  }
}

// ---------------------------------------------------------------------------
// Repository
// ---------------------------------------------------------------------------

class BookingsRepository {
  BookingsRepository(this._api);

  final ApiClient _api;

  Future<BookingPage> listMine({int page = 1, int pageSize = 50}) async {
    final response = asMap(
      await _api.get(
        '/me/bookings',
        query: {'page': page, 'pageSize': pageSize},
      ),
    );
    return BookingPage(
      bookings: asMapList(response['data']).map(Booking.fromJson).toList(),
      page: asInt(response['page'], page),
      pageSize: asInt(response['pageSize'], pageSize),
      total: asInt(response['total']),
    );
  }

  Future<Booking> create({
    required DateTime visitDate,
    required Map<int, int> quantities,
    required String idempotencyKey,
  }) async {
    final response = asMap(
      await _api.post(
        '/bookings',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {
          'visitDate': formatApiDate(visitDate),
          'items': [
            for (final entry in quantities.entries)
              if (entry.value > 0)
                {'ticketTypeId': entry.key, 'quantity': entry.value},
          ],
        },
      ),
    );
    return Booking.fromJson(asMap(response['data']));
  }

  Future<Booking> detail(int bookingId) async {
    final response = asMap(await _api.get('/bookings/$bookingId'));
    return Booking.fromJson(asMap(response['data']));
  }

  Future<Booking> cancel(int bookingId) async {
    final response = asMap(await _api.post('/bookings/$bookingId/cancel'));
    return Booking.fromJson(asMap(response['data']));
  }

  Future<PaymentInitiation> initiate({
    required String gateway,
    required int bookingId,
    required String idempotencyKey,
    String? flow,
  }) async {
    final body = <String, dynamic>{'bookingId': bookingId};
    if (flow != null && flow.isNotEmpty) body['flow'] = flow;
    final response = asMap(
      await _api.post(
        '/payments/$gateway/initiate',
        headers: {'Idempotency-Key': idempotencyKey},
        body: body,
      ),
    );
    final data = asMap(response['data']);
    return PaymentInitiation(
      payment: PaymentRecord.fromJson(asMap(data['payment'])),
      checkoutUrl: asStringOrNull(data['checkoutUrl']),
      mock: asBool(data['mock']),
      reused: asBool(data['reused']),
    );
  }

  Future<Booking> confirm({
    required String gateway,
    required int paymentId,
  }) async {
    final response = asMap(
      await _api.post(
        '/payments/$gateway/confirm',
        body: {'paymentId': paymentId},
      ),
    );
    return Booking.fromJson(asMap(response['data']));
  }

  Future<TicketDetail> ticket(int ticketId) async {
    final response = asMap(await _api.get('/tickets/$ticketId'));
    return TicketDetail.fromJson(asMap(response['data']));
  }
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final bookingsRepositoryProvider = Provider<BookingsRepository>(
  (ref) => BookingsRepository(ref.watch(apiClientProvider)),
);

/// Public endpoint; falls back to safe defaults while the API is cold.
final paymentConfigProvider = FutureProvider<PaymentConfig>((ref) async {
  try {
    final response = await ref.watch(apiClientProvider).get('/payments/config');
    final data = response is Map && response['data'] is Map
        ? asMap(response['data'])
        : asMap(response);
    return PaymentConfig.fromJson(data);
  } catch (_) {
    return const PaymentConfig(
      paymentsMode: 'live',
      esewaMode: 'test',
      defaultFlow: 'intent',
    );
  }
});

final bookingsLocalStoreProvider = Provider<BookingsLocalStore>(
  (ref) => BookingsLocalStore(ref.watch(sharedPreferencesProvider)),
);

final myBookingsProvider = FutureProvider.autoDispose<BookingsSnapshot>((ref) {
  return cacheOnSuccess(ref, () async {
    final repository = ref.watch(bookingsRepositoryProvider);
    final store = ref.watch(bookingsLocalStoreProvider);
    try {
      final page = await repository.listMine();
      await store.saveBookings(page.bookings);
      return BookingsSnapshot(bookings: page.bookings);
    } catch (error) {
      if (_isOfflineError(error)) {
        final cached = store.readBookings();
        if (cached != null) {
          return BookingsSnapshot(
            bookings: cached.bookings,
            cachedAt: cached.savedAt,
          );
        }
      }
      rethrow;
    }
  });
});

final bookingProvider = FutureProvider.autoDispose.family<Booking, int>((
  ref,
  id,
) async {
  return ref.watch(bookingsRepositoryProvider).detail(id);
});

final ticketProvider = FutureProvider.autoDispose.family<TicketDetail, int>((
  ref,
  id,
) async {
  final repository = ref.watch(bookingsRepositoryProvider);
  final store = ref.watch(bookingsLocalStoreProvider);
  try {
    final ticket = await repository.ticket(id);
    await store.saveTicket(ticket);
    return ticket;
  } catch (error) {
    if (_isOfflineError(error)) {
      final cached = store.readTicket(id);
      if (cached != null) {
        return cached.withCachedAt(DateTime.now());
      }
    }
    rethrow;
  }
});
