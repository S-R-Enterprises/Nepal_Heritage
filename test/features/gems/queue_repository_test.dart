import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nepal_heritage/features/gems/data/models/captured_fix.dart';
import 'package:nepal_heritage/features/gems/data/queue_repository.dart';

void main() {
  late AppDatabase db;
  late QueueRepository repo;

  final fix = CapturedFix(
    lat: 27.7172,
    lng: 85.3240,
    accuracyM: 12,
    capturedAt: DateTime.utc(2026, 1, 1, 12),
    isMocked: false,
  );

  setUp(() {
    db = AppDatabase.forTesting();
    repo = QueueRepository(db);
  });

  tearDown(() => db.close());

  Future<void> draft(String uuid, {String owner = 'uid-1'}) => repo.createDraft(
    localUuid: uuid,
    ownerUid: owner,
    photoRelPath: 'gems/$uuid/photo_1.jpg',
    photoBytes: 1234,
    fix: fix,
  );

  test('createDraft writes the row and its first photo atomically', () async {
    await draft('u1');
    final row = await repo.find('u1');
    expect(row, isNotNull);
    expect(row!.status, 'draft');
    expect(row.ownerUid, 'uid-1');
    expect(row.accuracyM, 12);
    final photos = await repo.photosFor('u1');
    expect(photos, hasLength(1));
    expect(photos.single.relPath, 'gems/u1/photo_1.jpg');
    expect(photos.single.bytes, 1234);
  });

  test('addPhoto attaches up to three photos and rejects a fourth', () async {
    await draft('u1');
    await repo.addPhoto(
      localUuid: 'u1',
      position: 2,
      relPath: 'gems/u1/photo_2.jpg',
    );
    await repo.addPhoto(
      localUuid: 'u1',
      position: 3,
      relPath: 'gems/u1/photo_3.jpg',
    );
    expect(await repo.photosFor('u1'), hasLength(3));
    expect(
      () => repo.addPhoto(
        localUuid: 'u1',
        position: 4,
        relPath: 'gems/u1/photo_4.jpg',
      ),
      throwsArgumentError,
    );
  });

  test('saveDetails marks pending and records an adjusted source', () async {
    await draft('u1');
    await repo.saveDetails(
      'u1',
      name: 'Quiet courtyard',
      category: 'temple',
      note: 'A hidden place',
      isSacred: true,
      adjLat: 27.72,
      adjLng: 85.33,
    );
    final row = await repo.find('u1');
    expect(row!.status, 'pending');
    expect(row.source, 'camera_adjusted');
    expect(row.isSacred, isTrue);
    expect(row.note, 'A hidden place');
    expect(row.adjLat, 27.72);
  });

  test(
    'markPending clears a previous failure so Send can retry immediately',
    () async {
      await draft('u1');
      await (db.update(
        db.gemSubmissions,
      )..where((t) => t.localUuid.equals('u1'))).write(
        GemSubmissionsCompanion(
          attempts: const Value(4),
          nextRetryAt: Value(DateTime.now().add(const Duration(hours: 1))),
          lastError: const Value('HTTP 500'),
        ),
      );

      await repo.markPending('u1');
      final row = await repo.find('u1');
      expect(row!.status, 'pending');
      expect(row.attempts, 0);
      expect(row.nextRetryAt, isNull);
      expect(row.lastError, isNull);
    },
  );

  test('claimDue is scoped to the owner and respects the limit', () async {
    for (var i = 1; i <= 4; i++) {
      await draft('u$i');
      await repo.saveDetails('u$i');
    }
    await draft('other', owner: 'uid-2');
    await repo.saveDetails('other');

    final first = await repo.claimDue(ownerUid: 'uid-1', limit: 3);
    expect(first, hasLength(3));
    expect(first.every((row) => row.status == 'uploading'), isTrue);
    final second = await repo.claimDue(ownerUid: 'uid-1', limit: 3);
    expect(second, hasLength(1));
    expect(second.single.localUuid, 'u4');
    expect(await repo.claimDue(ownerUid: 'uid-2'), hasLength(1));
  });

  test(
    'claimDue resets uploads that have been stuck for over 10 minutes',
    () async {
      await draft('stuck');
      await (db.update(
        db.gemSubmissions,
      )..where((t) => t.localUuid.equals('stuck'))).write(
        GemSubmissionsCompanion(
          status: const Value('uploading'),
          updatedAt: Value(
            DateTime.now().subtract(const Duration(minutes: 11)),
          ),
        ),
      );
      final claimed = await repo.claimDue(ownerUid: 'uid-1');
      expect(claimed, hasLength(1));
      expect(claimed.single.lastError, contains('interrupted'));
    },
  );

  test(
    'backoff is 1,2,4,8,16,32 minutes then six hours, plus up to 20% jitter',
    () {
      final expected = [1, 2, 4, 8, 16, 32, 360];
      for (var attempt = 0; attempt < expected.length; attempt++) {
        final minutes = QueueRepository.retryDelayForAttempt(attempt).inMinutes;
        expect(minutes, greaterThanOrEqualTo(expected[attempt]));
        expect(minutes, lessThanOrEqualTo((expected[attempt] * 1.2).floor()));
      }
    },
  );

  test(
    'setUploadedKey, markSent and markFailed update the right rows',
    () async {
      await draft('u1');
      final row = (await repo.find('u1'))!;
      await repo.setUploadedKey('u1-1', 'photo-key');
      expect((await repo.photosFor('u1')).single.uploadedKey, 'photo-key');

      await repo.markFailed(row, 'timeout');
      var updated = (await repo.find('u1'))!;
      expect(updated.status, 'failed');
      expect(updated.attempts, 1);
      expect(updated.lastError, 'timeout');
      expect(
        updated.nextRetryAt!.difference(DateTime.now()).inMinutes,
        lessThanOrEqualTo(1),
      );

      await repo.markSent('u1', 'server-9');
      updated = (await repo.find('u1'))!;
      expect(updated.status, 'sent');
      expect(updated.serverId, 'server-9');
      expect(updated.serverStatus, 'in_review');
    },
  );

  test('markRejected stops further retries', () async {
    await draft('u1');
    await repo.markRejected('u1', 'HTTP 422');
    final row = (await repo.find('u1'))!;
    expect(row.status, 'rejected_local');
    expect(row.nextRetryAt, isNull);
    expect(await repo.claimDue(ownerUid: 'uid-1'), isEmpty);
  });

  test('server statuses are mapped for display', () async {
    await draft('u1');
    await draft('u2');
    await draft('u3');
    await repo.applyServerStatuses([
      {'localUuid': 'u1', 'status': 'approved', 'id': '11', 'reviewNote': 'ok'},
      {'localUuid': 'u2', 'status': 'rejected'},
      {'localUuid': 'u3', 'status': 'pending'},
    ]);
    expect((await repo.find('u1'))!.serverStatus, 'published');
    expect((await repo.find('u2'))!.serverStatus, 'not_accepted');
    expect((await repo.find('u3'))!.serverStatus, 'in_review');
  });

  test(
    'terminal editor decisions delete local JPEGs but keep the status row',
    () async {
      final directory = await Directory.systemTemp.createTemp('nepal_gems');
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      final fileRepo = QueueRepository(
        db,
        storageDirectory: () async => directory,
      );
      await fileRepo.createDraft(
        localUuid: 'terminal',
        ownerUid: 'uid-1',
        photoRelPath: 'gems/terminal/photo_1.jpg',
        fix: fix,
      );
      final photo = File(
        p.join(directory.path, 'gems', 'terminal', 'photo_1.jpg'),
      );
      await photo.parent.create(recursive: true);
      await photo.writeAsBytes(const [1, 2, 3]);

      await fileRepo.applyServerStatuses([
        {'localUuid': 'terminal', 'status': 'approved', 'id': '31'},
      ]);

      expect(await photo.exists(), isFalse);
      final row = (await fileRepo.find('terminal'))!;
      expect(row.status, 'draft');
      expect(row.serverStatus, 'published');
      expect(row.serverId, '31');
    },
  );

  test('watchAll only streams rows for the given owner', () async {
    await draft('mine');
    await draft('theirs', owner: 'uid-2');
    final rows = await repo.watchAll('uid-1').first;
    expect(rows, hasLength(1));
    expect(rows.single.localUuid, 'mine');
  });
}
