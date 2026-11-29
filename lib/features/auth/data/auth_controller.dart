import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/app_preferences.dart';
import 'auth_repository.dart';
import 'auth_session_cache.dart';
import '../models/app_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider), FirebaseAuth.instance);
});

class AuthController extends AsyncNotifier<AppUser?> {
  static const _countryKey = 'country_code';

  AuthSessionCache get _cache =>
      AuthSessionCache(ref.read(sharedPreferencesProvider));

  @override
  Future<AppUser?> build() async {
    if (!ref.watch(firebaseReadyProvider)) return null;

    final cache = _cache;
    final subscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) {
      // Only a confirmed sign-out ends the session. A failed profile sync
      // must never be treated as one, or a valid user lands on /login.
      if (user == null && state.hasValue && state.value != null) {
        unawaited(_clearSession());
        state = const AsyncData(null);
      }
    });
    ref.onDispose(subscription.cancel);

    final cached = cache.read();
    if (cached != null) {
      // Restore the profile immediately so a cold start opens Home even when
      // the hosted API is asleep. Firebase still owns the real session.
      unawaited(_refreshInBackground(cache, name: cached.name));
      return cached;
    }

    final current = FirebaseAuth.instance.currentUser;
    if (current == null) return null;

    final result = await AsyncValue.guard(
      () => _sync(name: current.displayName),
    );
    if (result.hasValue && result.value != null) {
      await _saveSession(result.value!);
    }
    return result.value;
  }

  /// Re-syncs the profile after a cached session has been restored. Keeping a
  /// stale profile is always better than signing a Firebase user out because
  /// of a transient network error.
  Future<void> _refreshInBackground(
    AuthSessionCache cache, {
    String? name,
  }) async {
    try {
      var current = FirebaseAuth.instance.currentUser;
      if (current == null) {
        // Firebase can briefly report null while it restores persisted auth
        // on cold start. Give it a moment before deciding it is a sign-out.
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!ref.mounted) return;
        current = FirebaseAuth.instance.currentUser;
      }
      if (current == null) {
        await cache.clear();
        if (ref.mounted) state = const AsyncData(null);
        return;
      }

      final user = await _sync(name: name ?? current.displayName);
      if (!ref.mounted) return;
      // The user may have signed out while the refresh was in flight. Never
      // resurrect a session Firebase has already ended.
      if (FirebaseAuth.instance.currentUser == null) {
        await cache.clear();
        state = const AsyncData(null);
        return;
      }
      await cache.write(user);
      if (!ref.mounted) return;
      state = AsyncData(user);
    } catch (_) {
      // Keep the cached session. It will refresh on the next login, resume or
      // reconnect; a network failure is not a sign-out.
    }
  }

  Future<void> _saveSession(AppUser user) async {
    try {
      await _cache.write(user);
    } catch (_) {
      // The cache is best effort. Authentication itself still succeeds.
    }
  }

  Future<void> _clearSession() async {
    try {
      await _cache.clear();
    } catch (_) {
      // Nothing else to do; Firebase has already ended the session.
    }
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
    final result = await AsyncValue.guard(() => _sync());
    if (result.hasValue && result.value != null) {
      await _saveSession(result.value!);
    }
    state = result;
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
      await _saveSession(user);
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
      await _saveSession(user);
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
      await _saveSession(user);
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
    String? username,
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
          username: username,
          leaderboardOptIn: leaderboardOptIn,
        );
    await _saveSession(updated);
    state = AsyncData(updated);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    await _clearSession();
    state = const AsyncData(null);
  }

  Future<void> deleteAccount() async {
    await ref.read(authRepositoryProvider).deleteAccount();
    await _clearSession();
    state = const AsyncData(null);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);
