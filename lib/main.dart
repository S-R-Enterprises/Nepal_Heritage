import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/background/background_sync.dart';
import 'core/network/api_client.dart';
import 'core/storage/app_preferences.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();

  final preferences = await SharedPreferences.getInstance();
  var firebaseReady = false;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (error, stack) {
    debugPrint('Firebase is not configured: $error');
    debugPrintStack(stackTrace: stack);
  }
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        firebaseReadyProvider.overrideWithValue(firebaseReady),
      ],
      child: const NepalHeritageApp(),
    ),
  );

  // Registering the periodic sync is not needed for the first frame. Defer it
  // until after the app has started so WorkManager cannot delay launch.
  if (firebaseReady) {
    unawaited(_initBackgroundSyncSafely());
  }
}

Future<void> _initBackgroundSyncSafely() async {
  try {
    await initBackgroundSync();
  } catch (error, stack) {
    debugPrint('Background sync is not available: $error');
    debugPrintStack(stackTrace: stack);
  }
}
