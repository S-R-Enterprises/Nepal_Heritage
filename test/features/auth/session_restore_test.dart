import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nepal_heritage/core/router/app_router.dart';
import 'package:nepal_heritage/features/auth/data/auth_session_cache.dart';
import 'package:nepal_heritage/features/auth/models/app_user.dart';

AppUser _sampleUser() => const AppUser(
  id: 7,
  name: 'Aapar',
  email: 'aapar@example.com',
  phone: '+9779800000000',
  countryCode: 'NP',
  role: 'traveler',
  nickname: 'Aap',
  leaderboardOptIn: true,
  language: 'ne',
  totalXp: 120,
  levelNo: 3,
  createdAt: null,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthSessionCache', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
    });

    test('restores a signed-in profile without any network call', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = AuthSessionCache(prefs);
      final original = _sampleUser();

      await cache.write(original);
      final restored = cache.read();

      expect(restored, isNotNull);
      expect(restored!.id, original.id);
      expect(restored.name, original.name);
      expect(restored.email, original.email);
      expect(restored.role, original.role);
      expect(restored.totalXp, original.totalXp);
      expect(restored.language, original.language);
    });

    test('clears the cached profile on sign-out', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = AuthSessionCache(prefs);

      await cache.write(_sampleUser());
      await cache.clear();

      expect(cache.read(), isNull);
    });

    test('a corrupt cache does not crash startup', () async {
      SharedPreferences.setMockInitialValues({AuthSessionCache.key: '{bad json'});
      final prefs = await SharedPreferences.getInstance();

      expect(AuthSessionCache(prefs).read(), isNull);
    });
  });

  group('shouldShowLogin', () {
    final user = _sampleUser();

    test('a restored user stays inside the app', () {
      expect(
        shouldShowLogin(
          auth: AsyncValue.data(user),
          firebaseSignedIn: true,
        ),
        isFalse,
      );
    });

    test('a failed sync with a valid Firebase session does not go to login', () {
      expect(
        shouldShowLogin(
          auth: AsyncValue.error(
            StateError('Render is waking up'),
            StackTrace.empty,
          ),
          firebaseSignedIn: true,
        ),
        isFalse,
      );
    });

    test('a failed sync with no Firebase session does go to login', () {
      expect(
        shouldShowLogin(
          auth: AsyncValue.error(
            StateError('no token'),
            StackTrace.empty,
          ),
          firebaseSignedIn: false,
        ),
        isTrue,
      );
    });

    test('an actual sign-out goes to login', () {
      expect(
        shouldShowLogin(
          auth: const AsyncValue.data(null),
          firebaseSignedIn: false,
        ),
        isTrue,
      );
    });
  });
}
