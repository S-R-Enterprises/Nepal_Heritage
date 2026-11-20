import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../../features/gems/data/sync_service.dart';
import 'build_sync_for_background.dart';

const kGemSyncTask = 'gem-sync';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      if (task == kGemSyncTask) {
        final SyncService sync = await buildSyncServiceForBackground();
        await sync.runOnce();
      }
      return true;
    } on Object {
      // Let Workmanager retry according to its own backoff policy.
      return false;
    }
  });
}

/// Registers the 15-minute safety net. Workmanager is Android-only here; on
/// iOS the guaranteed trigger is the next app open (SyncTrigger).
Future<void> initBackgroundSync() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    'gem-sync-periodic',
    kGemSyncTask,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Call right after the user taps Save on the details form.
Future<void> scheduleGemSyncNow() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  await Workmanager().registerOneOffTask(
    'gem-sync-now',
    kGemSyncTask,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.replace,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 1),
  );
}
