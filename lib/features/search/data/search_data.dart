import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json_utils.dart';

class SearchResultItem {
  const SearchResultItem({
    required this.type,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.photoUrl,
    required this.meta,
  });

  final String type;
  final int id;
  final String title;
  final String? subtitle;
  final String? photoUrl;
  final Map<String, dynamic> meta;

  factory SearchResultItem.fromJson(Map<String, dynamic> json) =>
      SearchResultItem(
        type: asString(json['type']),
        id: asInt(json['id']),
        title: asString(json['title']),
        subtitle: asStringOrNull(json['subtitle']),
        photoUrl: asStringOrNull(json['photoUrl']),
        meta: asMap(json['meta']),
      );
}

final searchResultsProvider = FutureProvider.autoDispose
    .family<List<SearchResultItem>, ({String query, String type})>((
      ref,
      args,
    ) async {
      final api = ref.watch(apiClientProvider);
      final response = asMap(
        await api.get(
          '/search',
          query: {'q': args.query, 'type': args.type, 'limit': 20},
        ),
      );
      return asMapList(response['data'])
          .map(SearchResultItem.fromJson)
          .toList();
    });
