import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/app_preferences.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider), FirebaseAuth.instance);
});

class AuthController extends AsyncNotifier<AppUser?> {
  static const _countryKey = 'country_code';

  @override
  Future<AppUser?> build() async {
    if (!ref.watch(firebaseReadyProvider)) return null;

    final subscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) {
      if (user == null && state.hasValue && state.value != null) {
        state = const AsyncData(null);
      }
    });
    ref.onDispose(subscription.cancel);

    final current = FirebaseAuth.instance.currentUser;
    if (current == null) return null;
    return _sync(name: current.displayName);
  }

  String get _countryCode =>
      ref.read(sharedPreferencesProvider).getString(_countryKey) ?? 'NP';

  String get _language =>
      ref.read(sharedPreferencesProvider).getString('language') ?? 'en';

  Future<AppUser> _sync({String? name, String? phone}) {
    return ref
        .read(authRepositoryProvider)
        .sync(
          countryCode: _countryCode,
          name: name,
          phone: phone,
          language: _language,
        );
  }

  Future<void> retrySync() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _sync());
  }

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    try {
      final user = await ref
          .read(authRepositoryProvider)
          .signInWithEmail(
            email: email,
            password: password,
            countryCode: _countryCode,
            language: _language,
          );
      state = AsyncData(user);
    } catch (error, stack) {
      state = AsyncError(error, stack);
      rethrow;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String countryCode,
    String? phone,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(sharedPreferencesProvider)
          .setString(_countryKey, countryCode);
      final user = await ref
          .read(authRepositoryProvider)
          .registerWithEmail(
            name: name,
            email: email,
            password: password,
            countryCode: countryCode,
            phone: phone,
            language: _language,
          );
      state = AsyncData(user);
    } catch (error, stack) {
      state = AsyncError(error, stack);
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      final user = await ref
          .read(authRepositoryProvider)
          .signInWithGoogle(countryCode: _countryCode, language: _language);
      state = AsyncData(user);
    } catch (error, stack) {
      state = AsyncError(error, stack);
      rethrow;
    }
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? countryCode,
    String? language,
    String? nickname,
    bool? leaderboardOptIn,
  }) async {
    final updated = await ref
        .read(authRepositoryProvider)
        .updateProfile(
          name: name,
          phone: phone,
          countryCode: countryCode,
          language: language,
          nickname: nickname,
          leaderboardOptIn: leaderboardOptIn,
        );
    state = AsyncData(updated);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }

  Future<void> deleteAccount() async {
    await ref.read(authRepositoryProvider).deleteAccount();
    state = const AsyncData(null);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);
