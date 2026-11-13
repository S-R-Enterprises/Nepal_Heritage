import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json_utils.dart';

class GemPhoto {
  const GemPhoto({required this.id, required this.url});

  final int id;
  final String url;

  factory GemPhoto.fromJson(Map<String, dynamic> json) =>
      GemPhoto(id: asInt(json['id']), url: asString(json['url']));
}

class HiddenGem {
  const HiddenGem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.reviewNote,
    required this.createdAt,
    required this.photos,
    required this.submittedBy,
    required this.distanceKm,
  });

  final int id;
  final String name;
  final String description;
  final String category;
  final double latitude;
  final double longitude;
  final String status;
  final String? reviewNote;
  final DateTime? createdAt;
  final List<GemPhoto> photos;
  final String submittedBy;
  final double? distanceKm;

  String? get coverUrl => photos.isEmpty ? null : photos.first.url;

  factory HiddenGem.fromJson(Map<String, dynamic> json) => HiddenGem(
    id: asInt(json['id']),
    name: asString(json['name']),
    description: asString(json['description']),
    category: asString(json['category'], 'other'),
    latitude: asDouble(json['latitude']),
    longitude: asDouble(json['longitude']),
    status: asString(json['status'], 'pending'),
    reviewNote: asStringOrNull(json['reviewNote']),
    createdAt: asDate(json['createdAt']),
    photos: asMapList(json['photos']).map(GemPhoto.fromJson).toList(),
    submittedBy: asString(json['submittedBy']),
    distanceKm: asDoubleOrNull(json['distanceKm']),
  );
}

class GemFilter {
  const GemFilter({this.category, this.lat, this.lng});

  final String? category;
  final double? lat;
  final double? lng;

  Map<String, dynamic> toQuery() => {
        'pageSize': 50,
        'radiusKm': 25,
        if (category != null) 'category': category,
        if (lat != null && lng != null) 'lat': lat,
        if (lat != null && lng != null) 'lng': lng,
      };

  @override
  bool operator ==(Object other) =>
      other is GemFilter &&
      other.category == category &&
      other.lat == lat &&
      other.lng == lng;

  @override
  int get hashCode => Object.hash(category, lat, lng);
}

final gemsProvider =
    FutureProvider.autoDispose.family<List<HiddenGem>, GemFilter>((
  ref,
  filter,
) async {
  final api = ref.watch(apiClientProvider);
  final response = asMap(await api.get('/gems', query: filter.toQuery()));
  return asMapList(response['data']).map(HiddenGem.fromJson).toList();
});

final gemDetailProvider = FutureProvider.autoDispose.family<HiddenGem, int>((
  ref,
  id,
) async {
  final api = ref.watch(apiClientProvider);
  final response = await api.get('/gems/$id');
  return HiddenGem.fromJson(asMap(asMap(response)['data']));
});

final myGemsProvider = FutureProvider.autoDispose<List<HiddenGem>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final response = await api.get('/me/gems');
  return asMapList(asMap(response)['data']).map(HiddenGem.fromJson).toList();
});

class GemsRepository {
  GemsRepository(this._api);

  final ApiClient _api;

  Future<HiddenGem> submit({
    required String name,
    required String description,
    required String category,
    required double latitude,
    required double longitude,
    required List<String> photos,
  }) async {
    final response = await _api.post(
      '/gems',
      body: {
        'name': name,
        'description': description,
        'category': category,
        'latitude': latitude,
        'longitude': longitude,
        'photos': photos,
      },
    );
    return HiddenGem.fromJson(asMap(asMap(response)['data']));
  }

  Future<String> uploadImage({
    required List<int> bytes,
    required String fileName,
    required String contentType,
  }) async {
    final response = asMap(
      await _api.post(
        '/uploads',
        body: {
          'fileName': fileName,
          'contentType': contentType,
          'sizeBytes': bytes.length,
        },
      ),
    );
    final upload = asMap(response['data']);
    await _api.uploadBytes(
      asString(upload['uploadUrl']),
      bytes,
      asString(
        upload['headers'] is Map
            ? asMap(upload['headers'])['Content-Type']
            : contentType,
      ),
    );
    return asString(upload['publicUrl']);
  }
}

final gemsRepositoryProvider = Provider<GemsRepository>(
  (ref) => GemsRepository(ref.watch(apiClientProvider)),
);
