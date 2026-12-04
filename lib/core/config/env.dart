import 'package:flutter/foundation.dart';

abstract final class Env {
  static const _apiOverride = String.fromEnvironment('API_BASE_URL');
  static const _googleServerClientIdFallback =
      '347772264160-kigh9vjreo9aprh2ic5462nsl7am2kr7.apps.googleusercontent.com';
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: _googleServerClientIdFallback,
  );
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const convexSiteUrl = String.fromEnvironment(
    'CONVEX_SITE_URL',
    defaultValue: 'https://grateful-opossum-376.ap-southeast-2.convex.site',
  );

  static String get apiBaseUrl {
    if (_apiOverride.isNotEmpty) return _apiOverride;
    if (kIsWeb) return 'http://localhost:8080/api/v1';
    // Hosted API works from physical devices, emulators and iOS. Override with
    // --dart-define=API_BASE_URL=... for local development.
    return 'https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1';
  }

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
}
