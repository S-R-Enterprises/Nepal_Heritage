import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nepal_heritage/core/network/api_client.dart';
import 'package:nepal_heritage/features/auth/data/auth_controller.dart';
import 'package:nepal_heritage/features/auth/models/app_user.dart';
import 'package:nepal_heritage/features/events/data/events_data.dart';
import 'package:nepal_heritage/features/home/data/home_data.dart';

class FakeApiClient extends ApiClient {
  FakeApiClient(this._handler) : super(Dio());

  final Future<dynamic> Function(String path, Map<String, dynamic>? query)
  _handler;

  final List<String> calls = [];

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    calls.add('$path|${query?['when'] ?? ''}|${query?['pageSize'] ?? ''}');
    return _handler(path, query ?? const <String, dynamic>{});
  }
}

class FakeAuthController extends AuthController {
  @override
  Future<AppUser?> build() async => null;
}

Map<String, dynamic> get festivalJson => {
  'id': 7,
  'name': 'Indra Jatra 2026',
  'description': 'Kathmandu street festival.',
  'startDate': '2026-09-23T00:00:00.000Z',
  'endDate': '2026-09-29T00:00:00.000Z',
  'nepaliDateText': 'Ashwin 7 to 13, 2083 BS',
  'city': 'Kathmandu',
  'verified': false,
  'days': <dynamic>[],
};

Map<String, dynamic> get emptyHomeJson => {
  'data': {
    'user': {'id': 1, 'name': 'Rohan', 'nickname': 'Rohan'},
    'progress': <String, dynamic>{},
    'upcomingEvent': null,
    'festivals': <dynamic>[],
    'sites': <dynamic>[],
    'routes': <dynamic>[],
    'gems': <dynamic>[],
    'leaderboard': {'top': <dynamic>[], 'me': <String, dynamic>{}},
  },
};

void main() {
  test(
    'Home falls back to all festivals when /home has no upcoming ones',
    () async {
      final client = FakeApiClient((path, query) async {
        if (path == '/home') return emptyHomeJson;
        if (path == '/events') {
          return {
            'data': [festivalJson],
          };
        }
        throw StateError('Unexpected request: $path');
      });
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          authControllerProvider.overrideWith(FakeAuthController.new),
        ],
      );
      final subscription = container.listen(homeProvider, (_, _) {});
      addTearDown(subscription.close);
      addTearDown(container.dispose);

      final data = await container.read(homeProvider.future);

      expect(data.festivals, hasLength(1));
      expect(data.festivals.first.name, 'Indra Jatra 2026');
      expect(
        data.upcomingEvent,
        isNull,
        reason: 'Past festivals must not be labelled upcoming',
      );
      expect(client.calls, contains('/events|all|4'));
    },
  );

  test(
    'Festivals tab requests all festivals so seeded dates stay visible',
    () async {
      final client = FakeApiClient((path, query) async {
        if (path == '/events') {
          return {
            'data': [festivalJson],
          };
        }
        throw StateError('Unexpected request: $path');
      });
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(client)],
      );
      final subscription = container.listen(eventsProvider, (_, _) {});
      addTearDown(subscription.close);
      addTearDown(container.dispose);

      final events = await container.read(eventsProvider.future);

      expect(events, hasLength(1));
      expect(client.calls.single, '/events|all|50');
    },
  );
}
