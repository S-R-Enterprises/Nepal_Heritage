import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/heritage_images.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/cacheable_future.dart';
import '../../../core/utils/json_utils.dart';

class SiteSummary {
  const SiteSummary({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.heritageType,
    required this.unescoListed,
    required this.photoUrl,
    required this.priceFromNpr,
  });

  final int id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final String? address;
  final String heritageType;
  final bool unescoListed;
  final String? photoUrl;
  final int? priceFromNpr;

  factory SiteSummary.fromJson(Map<String, dynamic> json) {
    final id = asInt(json['id']);
    final name = asString(json['name']);
    return SiteSummary(
      id: id,
      name: name,
      description: asString(json['description']),
      latitude: asDouble(json['latitude']),
      longitude: asDouble(json['longitude']),
      address: asStringOrNull(json['address']),
      heritageType: asString(json['heritageType'], 'heritage'),
      unescoListed: asBool(json['unescoListed']),
      photoUrl:
          asStringOrNull(json['photoUrl']) ??
          HeritageImages.forSiteId(id) ??
          HeritageImages.forSiteName(name),
      priceFromNpr: asIntOrNull(json['priceFromNpr']),
    );
  }
}

class SitePhoto {
  const SitePhoto({
    required this.id,
    required this.url,
    required this.sortOrder,
  });

  final int id;
  final String url;
  final int sortOrder;

  factory SitePhoto.fromJson(Map<String, dynamic> json) => SitePhoto(
    id: asInt(json['id']),
    url: asString(json['url']),
    sortOrder: asInt(json['sortOrder']),
  );
}

class SiteHotel {
  const SiteHotel({
    required this.id,
    required this.name,
    required this.hotelType,
    required this.starGrade,
    required this.locallyOwned,
    required this.sponsored,
    required this.licenseVerified,
    required this.contact,
    required this.url,
  });

  final int id;
  final String name;
  final String hotelType;
  final int? starGrade;
  final bool locallyOwned;
  final bool sponsored;
  final bool licenseVerified;
  final String? contact;
  final String? url;

  factory SiteHotel.fromJson(Map<String, dynamic> json) => SiteHotel(
    id: asInt(json['id']),
    name: asString(json['name']),
    hotelType: asString(json['hotelType']),
    starGrade: asIntOrNull(json['starGrade']),
    locallyOwned: asBool(json['locallyOwned']),
    sponsored: asBool(json['sponsored']),
    licenseVerified: asBool(json['licenseVerified']),
    contact: asStringOrNull(json['contact']),
    url: asStringOrNull(json['url']),
  );
}

class SiteTicketType {
  const SiteTicketType({
    required this.id,
    required this.name,
    required this.category,
    required this.priceNpr,
    required this.dailyCapacity,
  });

  final int id;
  final String name;
  final String category;
  final int priceNpr;
  final int? dailyCapacity;

  factory SiteTicketType.fromJson(Map<String, dynamic> json) => SiteTicketType(
    id: asInt(json['id']),
    name: asString(json['name']),
    category: asString(json['category']),
    priceNpr: asInt(json['priceNpr']),
    dailyCapacity: asIntOrNull(json['dailyCapacity']),
  );
}

class SiteDetail {
  const SiteDetail({
    required this.id,
    required this.name,
    required this.nameNe,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.heritageType,
    required this.unescoListed,
    required this.photos,
    required this.hotels,
    required this.ticketTypes,
    required this.priceFromNpr,
  });

  final int id;
  final String name;
  final String? nameNe;
  final String description;
  final double latitude;
  final double longitude;
  final String? address;
  final String heritageType;
  final bool unescoListed;
  final List<SitePhoto> photos;
  final List<SiteHotel> hotels;
  final List<SiteTicketType> ticketTypes;
  final int? priceFromNpr;

  factory SiteDetail.fromJson(Map<String, dynamic> json) {
    final id = asInt(json['id']);
    final name = asString(json['name']);
    final photos = asMapList(json['photos']).map(SitePhoto.fromJson).toList();
    final fallback =
        HeritageImages.forSiteId(id) ?? HeritageImages.forSiteName(name);
    return SiteDetail(
      id: id,
      name: name,
      nameNe: asStringOrNull(json['nameNe']),
      description: asString(json['description']),
      latitude: asDouble(json['latitude']),
      longitude: asDouble(json['longitude']),
      address: asStringOrNull(json['address']),
      heritageType: asString(json['heritageType'], 'heritage'),
      unescoListed: asBool(json['unescoListed']),
      photos: photos.isNotEmpty
          ? photos
          : [
              if (fallback != null)
                SitePhoto(id: 0, url: fallback, sortOrder: 0),
            ],
      hotels: asMapList(json['hotels']).map(SiteHotel.fromJson).toList(),
      ticketTypes: asMapList(json['ticketTypes'])
          .map(SiteTicketType.fromJson)
          .toList(),
      priceFromNpr: asIntOrNull(json['priceFromNpr']),
    );
  }
}

final sitesProvider = FutureProvider.autoDispose<List<SiteSummary>>((ref) {
  return cacheOnSuccess(ref, () async {
    final api = ref.watch(apiClientProvider);
    final response = asMap(await api.get('/sites', query: {'pageSize': 50}));
    return asMapList(response['data']).map(SiteSummary.fromJson).toList();
  });
});

final siteDetailProvider = FutureProvider.autoDispose.family<SiteDetail, int>((
  ref,
  id,
) async {
  final api = ref.watch(apiClientProvider);
  final response = await api.get('/sites/$id');
  return SiteDetail.fromJson(asMap(asMap(response)['data']));
});
