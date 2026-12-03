import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/heritage_images.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/cacheable_future.dart';
import '../../../core/utils/json_utils.dart';

class NearestSite {
  const NearestSite({required this.id, required this.name});

  final int id;
  final String name;

  factory NearestSite.fromJson(Map<String, dynamic> json) =>
      NearestSite(id: asInt(json['id']), name: asString(json['name']));
}

class TrekSummary {
  const TrekSummary({
    required this.id,
    required this.name,
    required this.region,
    required this.difficulty,
    required this.durationDays,
    required this.description,
    required this.nearestSite,
    this.coverUrl,
  });

  final int id;
  final String name;
  final String region;
  final String difficulty;
  final int durationDays;
  final String description;
  final NearestSite? nearestSite;
  final String? coverUrl;

  factory TrekSummary.fromJson(Map<String, dynamic> json) {
    final nearest = json['nearestSite'];
    final id = asInt(json['id']);
    final name = asString(json['name']);
    return TrekSummary(
      id: id,
      name: name,
      region: asString(json['region']),
      difficulty: asString(json['difficulty'], 'moderate'),
      durationDays: asInt(json['durationDays'], 1),
      description: asString(json['description']),
      nearestSite: nearest is Map ? NearestSite.fromJson(asMap(nearest)) : null,
      coverUrl:
          asStringOrNull(json['coverUrl']) ??
          HeritageImages.forTrekId(id) ??
          HeritageImages.forTrekName(name),
    );
  }
}

final treksProvider = FutureProvider.autoDispose<List<TrekSummary>>((ref) {
  return cacheOnSuccess(ref, () async {
    final api = ref.watch(apiClientProvider);
    final response = asMap(await api.get('/routes', query: {'pageSize': 50}));
    return asMapList(response['data']).map(TrekSummary.fromJson).toList();
  });
});

final trekDetailProvider = FutureProvider.autoDispose.family<TrekSummary, int>((
  ref,
  id,
) async {
  final api = ref.watch(apiClientProvider);
  final response = await api.get('/routes/$id');
  return TrekSummary.fromJson(asMap(asMap(response)['data']));
});
