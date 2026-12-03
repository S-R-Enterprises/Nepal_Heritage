import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/network/api_client.dart';
import '../../../core/network/convex_upload_client.dart';
import '../../../core/storage/app_preferences.dart';
import '../../auth/data/auth_controller.dart';
import '../data/gallery_service.dart';
import '../data/gems_api.dart';
import '../data/local/database_provider.dart';
import '../data/location_service.dart';
import '../data/queue_repository.dart';
import '../data/sync_service.dart';
import 'capture_controller.dart';
import 'location_onboarding.dart';
import 'sync_trigger.dart';

final gemDatabaseProvider = FutureProvider<AppDatabase>((ref) async {
  final database = await openGemDatabase();
  ref.onDispose(database.close);
  return database;
});

final queueRepositoryProvider = FutureProvider<QueueRepository>((ref) async {
  return QueueRepository(await ref.watch(gemDatabaseProvider.future));
});

final gemsApiProvider = Provider<GemsApi>((ref) {
  final api = GemsApi(ref.watch(dioProvider));
  ref.onDispose(api.close);
  return api;
});

final locationServiceProvider = Provider<LocationService>((ref) {
  final service = LocationService();
  ref.onDispose(service.dispose);
  return service;
});

final locationOnboardingProvider = Provider<LocationOnboarding>((ref) {
  return LocationOnboarding(ref.watch(sharedPreferencesProvider));
});

/// Router-visible copy of the first-launch flag. The screen writes the real
/// preference through [LocationOnboarding]; this notifier only refreshes the
/// router once that write has finished.
class LocationPromptController extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(LocationOnboarding.key) ??
      false;

  void markAsked() => state = true;
}

final locationPromptedProvider =
    NotifierProvider<LocationPromptController, bool>(
      LocationPromptController.new,
    );

final galleryServiceProvider = Provider<GalleryService>((ref) {
  return GalleryService();
});

/// The Gems pager hides the main bottom tabs while the camera or Memories
/// page is on screen. The app shell watches this so the camera is truly full
/// screen; leaving Gems always resets it to true.
class BottomNavController extends Notifier<bool> {
  @override
  bool build() => true;

  void hide() => state = false;

  void show() => state = true;
}

final showBottomNavProvider = NotifierProvider<BottomNavController, bool>(
  BottomNavController.new,
);

/// The signed-in Firebase UID. Watching auth makes every queue stream switch
/// when a different account signs in on the same phone.
final gemOwnerUidProvider = Provider<String?>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  ref.watch(authControllerProvider);
  if (!ready) return null;
  try {
    return FirebaseAuth.instance.currentUser?.uid;
  } on Object {
    return null;
  }
});

final syncServiceProvider = FutureProvider<SyncService>((ref) async {
  final queue = await ref.watch(queueRepositoryProvider.future);
  return SyncService(
    queue,
    ref.watch(gemsApiProvider),
    ref.watch(convexUploadClientProvider),
    isOnline: deviceIsOnline,
    currentUid: () => ref.read(gemOwnerUidProvider),
  );
});

final captureControllerProvider = FutureProvider<CaptureController>((
  ref,
) async {
  return CaptureController(
    await ref.watch(queueRepositoryProvider.future),
    currentUid: () {
      final uid = ref.read(gemOwnerUidProvider);
      if (uid == null || uid.isEmpty) {
        throw StateError('Sign in before sending a gem');
      }
      return uid;
    },
  );
});

final localSubmissionsProvider = StreamProvider<List<GemSubmission>>((
  ref,
) async* {
  final uid = ref.watch(gemOwnerUidProvider);
  if (uid == null || uid.isEmpty) {
    yield const <GemSubmission>[];
    return;
  }
  final queue = await ref.watch(queueRepositoryProvider.future);
  yield* queue.watchAll(uid);
});

final gemPhotosProvider = FutureProvider.family<List<GemPhotoLocal>, String>((
  ref,
  localUuid,
) async {
  final queue = await ref.watch(queueRepositoryProvider.future);
  return queue.photosFor(localUuid);
});

/// Resolves a queued photo's relative path to a file on disk.
final gemPhotoFileProvider = FutureProvider.family<File?, String>((
  ref,
  relPath,
) async {
  final storage = await gemStorageDirectory();
  final file = File(p.join(storage.path, relPath));
  return await file.exists() ? file : null;
});

/// Kept alive by NepalHeritageApp so triggers run for the whole session.
final syncTriggerProvider = Provider<SyncTrigger>((ref) {
  final trigger = SyncTrigger(() => ref.read(syncServiceProvider.future));
  final initialUid = ref.read(gemOwnerUidProvider);
  if (initialUid != null && initialUid.isNotEmpty) trigger.start();
  ref.listen<String?>(gemOwnerUidProvider, (previous, uid) {
    if (uid == null || uid.isEmpty) {
      trigger.stop();
    } else {
      trigger.start();
    }
  });
  ref.onDispose(trigger.dispose);
  return trigger;
});

Future<bool> deviceIsOnline() async {
  final results = await Connectivity().checkConnectivity();
  return !results.contains(ConnectivityResult.none);
}
