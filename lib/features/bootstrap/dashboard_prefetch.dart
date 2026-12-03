import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../auth/data/auth_controller.dart';
import '../bookings/data/bookings_data.dart';
import '../events/data/events_data.dart';
import '../gems/data/gems_data.dart';
import '../home/data/home_data.dart';
import '../progress/data/progress_data.dart';
import '../sites/data/sites_data.dart';
import '../treks/data/treks_data.dart';

/// Lets the router hold the branded splash until the first data fetch has had
/// a short chance to finish. A slow/cold API still hands off after the timeout.
class DashboardPrefetchController extends Notifier<bool> {
  @override
  bool build() => false;

  void markPending() => state = false;

  void markReady() => state = true;
}

final dashboardPrefetchReadyProvider =
    NotifierProvider<DashboardPrefetchController, bool>(
      DashboardPrefetchController.new,
    );

/// Warms the tab data while the branded splash is on screen.
///
/// A failed request is ignored here: the destination screen owns its error
/// state. Cached results are invalidated when the signed-in user changes so
/// one account's data can never be shown to another.
final dashboardPrefetchProvider = Provider<void>((ref) {
  int? warmedUserId;
  var started = false;
  StreamSubscription<User?>? authSubscription;

  ref.onDispose(() => authSubscription?.cancel());

  void setReady(bool ready) {
    if (!ref.mounted) return;
    final controller = ref.read(dashboardPrefetchReadyProvider.notifier);
    if (ready) {
      controller.markReady();
    } else {
      controller.markPending();
    }
  }

  void invalidateDashboard() {
    ref.invalidate(homeProvider);
    ref.invalidate(eventsProvider);
    ref.invalidate(gemsProvider);
    ref.invalidate(sitesProvider);
    ref.invalidate(treksProvider);
    ref.invalidate(myBookingsProvider);
    ref.invalidate(myGemsProvider);
    ref.invalidate(progressProvider);
    ref.invalidate(leaderboardProvider);
    setReady(false);
  }

  Future<void> settle(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {
      // The screen shows the error/refetch UI if the request failed.
    }
  }

  void warm() {
    if (started) return;
    started = true;
    setReady(false);

    final requests = <Future<void>>[
      settle(ref.read(homeProvider.future)),
      settle(ref.read(eventsProvider.future)),
      settle(ref.read(sitesProvider.future)),
      settle(ref.read(treksProvider.future)),
      settle(ref.read(myBookingsProvider.future)),
      settle(ref.read(gemsProvider(const GemFilter()).future)),
      settle(ref.read(leaderboardProvider('all').future)),
    ];

    unawaited(
      Future.wait(requests)
          .timeout(
            const Duration(milliseconds: 2500),
            onTimeout: () => const <void>[],
          )
          .whenComplete(() => setReady(true)),
    );
  }

  void waitForSession(int userId) {
    if (authSubscription != null) return;
    if (!ref.read(firebaseReadyProvider)) {
      // No Firebase on this build: let the screens load with whatever auth
      // is available instead of holding the splash.
      setReady(true);
      return;
    }
    // Firebase often restores its persisted session well after the cached
    // profile appears. Keep listening instead of giving up after one retry;
    // otherwise the first Gems/Home visit fetches everything cold.
    authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      (user) {
        if (!ref.mounted || warmedUserId != userId) return;
        if (user != null) {
          warm();
        } else {
          setReady(true);
        }
      },
      onError: (_) {
        if (ref.mounted) setReady(true);
      },
    );
    // Hand the splash off quickly. The listener above still warms the data as
    // soon as the session arrives, even if that is after the first frame.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (ref.mounted && !started && warmedUserId == userId) setReady(true);
      }),
    );
  }

  void maybeWarm(int userId) {
    // Wait for the persisted Firebase session so the first requests carry a
    // real ID token rather than triggering a 401 sign-out.
    if (FirebaseAuth.instance.currentUser != null) {
      warm();
      return;
    }
    waitForSession(userId);
  }

  ref.listen(authControllerProvider, (_, next) {
    final user = next.value;
    if (user == null) {
      authSubscription?.cancel();
      authSubscription = null;
      if (warmedUserId != null) {
        invalidateDashboard();
        warmedUserId = null;
        started = false;
      }
      return;
    }

    if (warmedUserId != null && warmedUserId != user.id) {
      authSubscription?.cancel();
      authSubscription = null;
      invalidateDashboard();
      started = false;
    }
    warmedUserId = user.id;
    maybeWarm(user.id);
  }, fireImmediately: true);
});
