import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/heritage_images.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/cacheable_future.dart';
import '../../../core/utils/json_utils.dart';

class EventDay {
  const EventDay({
    required this.id,
    required this.dayNumber,
    required this.date,
    required this.title,
    required this.place,
    required this.latitude,
    required this.longitude,
    required this.notes,
  });

  final int id;
  final int dayNumber;
  final DateTime? date;
  final String title;
  final String place;
  final double? latitude;
  final double? longitude;
  final String? notes;

  factory EventDay.fromJson(Map<String, dynamic> json) => EventDay(
    id: asInt(json['id']),
    dayNumber: asInt(json['dayNumber'], 1),
    date: asDate(json['date']),
    title: asString(json['title']),
    place: asString(json['place']),
    latitude: asDoubleOrNull(json['latitude']),
    longitude: asDoubleOrNull(json['longitude']),
    notes: asStringOrNull(json['notes']),
  );
}

class HeritageEvent {
  const HeritageEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.nepaliDateText,
    required this.city,
    required this.verified,
    required this.verifiedBy,
    required this.verifiedAt,
    required this.days,
    this.coverUrl,
  });

  final int id;
  final String name;
  final String description;
  final DateTime? startDate;
  final DateTime? endDate;
  final String nepaliDateText;
  final String city;
  final bool verified;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final List<EventDay> days;
  final String? coverUrl;

  factory HeritageEvent.fromJson(Map<String, dynamic> json) {
    final id = asInt(json['id']);
    final name = asString(json['name']);
    return HeritageEvent(
      id: id,
      name: name,
      description: asString(json['description']),
      startDate: asDate(json['startDate']),
      endDate: asDate(json['endDate']),
      nepaliDateText: asString(json['nepaliDateText']),
      city: asString(json['city']),
      verified: asBool(json['verified']),
      verifiedBy: asStringOrNull(json['verifiedBy']),
      verifiedAt: asDate(json['verifiedAt']),
      days: asMapList(json['days']).map(EventDay.fromJson).toList(),
      coverUrl:
          asStringOrNull(json['coverUrl']) ??
          HeritageImages.forEventId(id) ??
          HeritageImages.forEventName(name),
    );
  }
}

final eventsProvider = FutureProvider.autoDispose<List<HeritageEvent>>((ref) {
  return cacheOnSuccess(ref, () async {
    final api = ref.watch(apiClientProvider);
    final response = asMap(
      await api.get('/events', query: {'when': 'all', 'pageSize': 50}),
    );
    final events = asMapList(response['data'])
        .map(HeritageEvent.fromJson)
        .toList();

    // The API sorts by start date, which puts old festivals first. Show what
    // is running now, then what is coming next, and only then recent history.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    events.sort((a, b) {
      final aStart = a.startDate;
      final bStart = b.startDate;
      final aEnd = a.endDate ?? aStart;
      final bEnd = b.endDate ?? bStart;
      final aLive = aEnd != null && !aEnd.isBefore(today);
      final bLive = bEnd != null && !bEnd.isBefore(today);
      if (aLive != bLive) return aLive ? -1 : 1;
      if (aStart == null) return bStart == null ? 0 : 1;
      if (bStart == null) return -1;
      if (!aLive) return bStart.compareTo(aStart);
      final aOngoing = aStart.isBefore(today);
      final bOngoing = bStart.isBefore(today);
      if (aOngoing != bOngoing) return aOngoing ? -1 : 1;
      return aStart.compareTo(bStart);
    });
    return events;
  });
});

final eventDetailProvider = FutureProvider.autoDispose
    .family<HeritageEvent, int>((ref, id) async {
      final api = ref.watch(apiClientProvider);
      final response = await api.get('/events/$id');
      return HeritageEvent.fromJson(asMap(asMap(response)['data']));
    });
