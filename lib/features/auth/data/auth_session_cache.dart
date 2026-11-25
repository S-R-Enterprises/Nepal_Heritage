import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/json_utils.dart';
import '../models/app_user.dart';

/// Stores the last successfully synced user profile on the device.
///
/// Firebase owns the real authentication session. This cache only lets a cold
/// start restore the profile immediately, without waiting for the hosted API
/// to wake up. A stale cache is always refreshed in the background.
class AuthSessionCache {
  AuthSessionCache(this._prefs);

  static const key = 'cached_app_user';

  final SharedPreferences _prefs;

  AppUser? read() {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return AppUser.fromJson(asMap(decoded));
    } catch (_) {
      // A corrupt cache must never block startup or sign a user out.
      return null;
    }
  }

  Future<void> write(AppUser user) =>
      _prefs.setString(key, jsonEncode(user.toJson()));

  Future<void> clear() => _prefs.remove(key);
}
