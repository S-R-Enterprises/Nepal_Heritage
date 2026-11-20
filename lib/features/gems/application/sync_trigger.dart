import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../data/sync_service.dart';

/// Starts foreground sync after login, when connectivity returns and whenever
/// the app resumes. All three paths call the same SyncService.runOnce().
class SyncTrigger with WidgetsBindingObserver {
  SyncTrigger(
    this._syncFuture, {
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  final Future<SyncService> Function() _syncFuture;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _observing = false;
  bool _disposed = false;

  Future<void> start() async {
    if (_disposed || _observing) return;
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) _run();
    });
    await _run();
  }

  void stop() {
    if (!_observing) return;
    _observing = false;
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _run();
  }

  Future<void> _run() async {
    if (_disposed) return;
    try {
      final sync = await _syncFuture();
      if (!_disposed && _observing) await sync.runOnce();
    } on Object {
      // A failed trigger must never crash the app; retries are scheduled by
      // the queue's backoff.
    }
  }

  void dispose() {
    _disposed = true;
    stop();
  }
}
