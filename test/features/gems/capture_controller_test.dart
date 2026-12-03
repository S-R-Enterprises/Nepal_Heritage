import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nepal_heritage/features/gems/application/capture_controller.dart';
import 'package:nepal_heritage/features/gems/data/models/captured_fix.dart';
import 'package:nepal_heritage/features/gems/data/queue_repository.dart';

void main() {
  late AppDatabase db;
  late QueueRepository repo;
  late Directory storage;
  late Directory cache;
  late CaptureController controller;
  late int syncSchedules;

  final fix = CapturedFix(
    lat: 27.7172,
    lng: 85.324,
    accuracyM: 12,
    capturedAt: DateTime.utc(2026, 1, 1, 12),
    isMocked: false,
  );

  setUp(() async {
    db = AppDatabase.forTesting();
    repo = QueueRepository(db);
    storage = await Directory.systemTemp.createTemp('nh_storage_');
    cache = await Directory.systemTemp.createTemp('nh_cache_');
    syncSchedules = 0;
    controller = CaptureController(
      repo,
      currentUid: () => 'uid-1',
      storageDirectory: () async => storage,
      cacheDirectory: () async => cache,
      scheduleSync: () async => syncSchedules++,
    );
  });

  tearDown(() async {
    db.close();
    storage.deleteSync(recursive: true);
    cache.deleteSync(recursive: true);
  });

  File tempShot(String id) {
    final file = File(p.join(cache.path, 'shot_$id.jpg'));
    file.writeAsBytesSync(const [0xff, 0xd8, 0xff, 0xd9]);
    return file;
  }

  test(
    'Send moves the photo into app storage and queues it as pending',
    () async {
      final shot = CapturedShot(
        id: '11111111-2222-4333-8444-555555555555',
        tempPath: tempShot('send').path,
        fix: fix,
      );

      await controller.send(shot);

      final saved = File(p.join(storage.path, 'gems', shot.id, 'photo_1.jpg'));
      expect(saved.existsSync(), isTrue);
      expect(
        File(shot.tempPath).existsSync(),
        isFalse,
        reason: 'cache is cleaned',
      );
      expect(syncSchedules, 1);

      final row = await repo.find(shot.id);
      expect(row, isNotNull);
      expect(row!.status, 'pending');
      expect(row.ownerUid, 'uid-1');
      expect(row.accuracyM, 12);

      final photos = await repo.photosFor(shot.id);
      expect(photos.single.relPath, p.join('gems', shot.id, 'photo_1.jpg'));
      expect(photos.single.bytes, 4);
    },
  );

  test(
    'Discard deletes only the temporary file and never queues anything',
    () async {
      final shot = CapturedShot(
        id: '22222222-3333-4444-8555-666666666666',
        tempPath: tempShot('discard').path,
        fix: fix,
      );

      await controller.discard(shot);

      expect(File(shot.tempPath).existsSync(), isFalse);
      expect(await repo.find(shot.id), isNull);
      expect(syncSchedules, 0);
    },
  );
}
