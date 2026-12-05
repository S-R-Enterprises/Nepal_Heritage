import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_messenger.dart';
import '../../core/network/api_client.dart';
import '../../core/router/app_router.dart';
import 'data/notifications_data.dart';

/// Starts FCM after the first frame. Nothing here blocks app startup: a
/// missing FCM token or a denied permission simply leaves the in-app feed.
final pushBootstrapProvider = Provider<void>((ref) {
  if (kIsWeb) return;
  if (!ref.watch(firebaseReadyProvider)) return;
  unawaited(_PushManager(ref, ref.watch(apiClientProvider)).start());
});

class _PushManager {
  _PushManager(this._ref, this._api);

  final Ref _ref;
  final ApiClient _api;
  String? _lastToken;
  bool _permissionRequested = false;

  Future<void> start() async {
    final messaging = FirebaseMessaging.instance;

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpened);
    // 17.x renames this stream to onRegistered, but that one emits the
    // installation id, not the registration token our backend needs.
    // ignore: deprecated_member_use
    messaging.onTokenRefresh.listen(_registerToken);
    FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);

    // Do not race the intro animation for a permission dialog.
    await Future<void>.delayed(const Duration(seconds: 2));
    await _ensurePermission(messaging);
    await _registerCurrentToken(messaging);

    unawaited(() async {
      final initial = await messaging.getInitialMessage();
      if (initial != null) _onMessageOpened(initial);
    }());
  }

  Future<void> _ensurePermission(FirebaseMessaging messaging) async {
    if (_permissionRequested) return;
    _permissionRequested = true;
    try {
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (error) {
      debugPrint('Notification permission is not available: $error');
    }
  }

  Future<void> _registerCurrentToken(FirebaseMessaging messaging) async {
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      await _ensurePermission(messaging);
      // ignore: deprecated_member_use
      await _registerToken(await messaging.getToken());
    } catch (error) {
      debugPrint('FCM token is not available: $error');
    }
  }

  Future<void> _registerToken(String? token) async {
    if (token == null || token.isEmpty) return;
    if (FirebaseAuth.instance.currentUser == null) return;
    _lastToken = token;
    try {
      await _api.post(
        '/me/device-tokens',
        body: {
          'fcmToken': token,
          'platform': defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        },
      );
    } catch (error) {
      // The API may be cold or still on an older deployment. Registration is
      // retried on the next launch and token refresh.
      debugPrint('Could not register the device token: $error');
    }
  }

  void _onAuthChanged(User? user) {
    if (user == null) {
      unawaited(_unregisterCurrentToken());
    } else {
      unawaited(_registerCurrentToken(FirebaseMessaging.instance));
    }
  }

  Future<void> _unregisterCurrentToken() async {
    var token = _lastToken;
    _lastToken = null;
    if (token == null) {
      try {
        // ignore: deprecated_member_use
        token = await FirebaseMessaging.instance.getToken();
      } catch (_) {
        return;
      }
    }
    if (token == null || token.isEmpty) return;
    try {
      await _api.delete(
        '/me/device-tokens?fcmToken=${Uri.encodeQueryComponent(token)}',
      );
    } catch (_) {
      // Best effort: the server also re-assigns tokens on the next sign-in.
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    _ref.invalidate(serverNotificationsProvider);
    _ref.invalidate(notificationsFeedProvider);
    final title = message.notification?.title ?? message.data['title'];
    final body = message.notification?.body ?? message.data['body'];
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }
    final messenger = appMessengerKey.currentState;
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null && title.isNotEmpty)
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (body != null && body.isNotEmpty) Text(body),
          ],
        ),
      ),
    );
  }

  void _onMessageOpened(RemoteMessage message) {
    final route = message.data['route'];
    if (route is! String || route.isEmpty) return;
    try {
      _ref.read(routerProvider).push(route);
    } catch (error) {
      debugPrint('Could not open the notification route: $error');
    }
  }
}
