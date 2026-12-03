import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import 'local/app_database.dart';
import 'local/database_provider.dart';
import 'models/captured_fix.dart';

export 'local/app_database.dart';

/// The subset of the queue the sync service needs. Kept as an interface so
/// sync can be tested without a real database.
abstract class SyncQueue {
  Future<List<GemSubmission>> claimDue({
    required String ownerUid,
    int limit = 3,
  });

  Future<List<GemPhotoLocal>> photosFor(String localUuid);

  Future<void> setUploadedKey(String photoId, String key);

  Future<void> markSent(String localUuid, String serverId);

  Future<void> markFailed(GemSubmission submission, String error);

  Future<void> markRejected(String localUuid, String message);

  Future<void> applyServerStatuses(List<Map<String, dynamic>> items);
}

class QueueRepository implements SyncQueue {
  QueueRepository(
    this.db, {
    Random? random,
    Future<Directory> Function()? storageDirectory,
  }) : _random = random ?? Random(),
       _storageDirectory = storageDirectory ?? gemStorageDirectory;

  final AppDatabase db;
  final Random _random;
  final Future<Directory> Function() _storageDirectory;

  static const maxAttempts = 10;

  /// 1, 2, 4, 8, 16, 32 minutes, then every six hours, with up to 20 %
  /// jitter so many phones do not retry at the same instant.
  static Duration retryDelayForAttempt(int attempts, {Random? random}) {
    final step = attempts < 0 ? 0 : attempts;
    final minutes = step >= 6 ? 360 : pow(2, step).toInt();
    final fraction = (random?.nextDouble() ?? 0) * 0.2;
    final micros = (Duration(minutes: minutes).inMicroseconds * (1 + fraction))
        .round();
    return Duration(microseconds: micros);
  }

  /// Creates the row and its first photo in one transaction. Called at shutter
  /// time, before any network or UI work; a failure leaves no half-saved gem.
  Future<void> createDraft({
    required String localUuid,
    required String ownerUid,
    required String photoRelPath,
    required CapturedFix fix,
    int photoBytes = 0,
  }) async {
    await db.transaction(() async {
      await db
          .into(db.gemSubmissions)
          .insert(
            GemSubmissionsCompanion.insert(
              localUuid: localUuid,
              ownerUid: ownerUid,
              lat: fix.lat,
              lng: fix.lng,
              accuracyM: fix.accuracyM,
              capturedAt: fix.capturedAt,
              isMocked: Value(fix.isMocked),
            ),
          );
      await db
          .into(db.gemPhotosLocal)
          .insert(
            GemPhotosLocalCompanion.insert(
              id: '$localUuid-1',
              localUuid: localUuid,
              position: 1,
              relPath: photoRelPath,
              bytes: Value(photoBytes),
            ),
          );
    });
  }

  /// Attaches photo 2 or 3 to an existing draft.
  Future<void> addPhoto({
    required String localUuid,
    required int position,
    required String relPath,
    int bytes = 0,
  }) async {
    if (position < 2 || position > 3) {
      throw ArgumentError.value(position, 'position', 'Must be 2 or 3');
    }
    await db
        .into(db.gemPhotosLocal)
        .insert(
          GemPhotosLocalCompanion.insert(
            id: '$localUuid-$position',
            localUuid: localUuid,
            position: position,
            relPath: relPath,
            bytes: Value(bytes),
          ),
        );
  }

  /// Moves a sent draft into the sync queue without adding user-typed data.
  Future<void> markPending(String localUuid) {
    return (db.update(
      db.gemSubmissions,
    )..where((t) => t.localUuid.equals(localUuid))).write(
      GemSubmissionsCompanion(
        status: const Value('pending'),
        serverStatus: const Value(null),
        attempts: const Value(0),
        nextRetryAt: const Value(null),
        lastError: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> saveDetails(
    String localUuid, {
    String? name,
    String? category,
    String? note,
    bool isSacred = false,
    double? adjLat,
    double? adjLng,
  }) {
    return (db.update(
      db.gemSubmissions,
    )..where((t) => t.localUuid.equals(localUuid))).write(
      GemSubmissionsCompanion(
        name: Value(name),
        category: Value(category),
        note: Value(note),
        isSacred: Value(isSacred),
        adjLat: Value(adjLat),
        adjLng: Value(adjLng),
        source: Value(
          adjLat != null && adjLng != null ? 'camera_adjusted' : 'camera',
        ),
        status: const Value('pending'),
        serverStatus: const Value(null),
        attempts: const Value(0),
        nextRetryAt: const Value(null),
        lastError: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Resets crashed uploads, then atomically claims up to [limit] due rows.
  @override
  Future<List<GemSubmission>> claimDue({
    required String ownerUid,
    int limit = 3,
  }) async {
    return db.transaction(() async {
      final stale = DateTime.now().subtract(const Duration(minutes: 10));
      await (db.update(db.gemSubmissions)..where(
            (t) =>
                t.ownerUid.equals(ownerUid) &
                t.status.equals('uploading') &
                t.updatedAt.isSmallerThanValue(stale),
          ))
          .write(
            const GemSubmissionsCompanion(
              status: Value('pending'),
              lastError: Value('Upload interrupted, retrying'),
            ),
          );

      final now = DateTime.now();
      final due =
          await (db.select(db.gemSubmissions)
                ..where(
                  (t) =>
                      t.ownerUid.equals(ownerUid) &
                      t.status.isIn(['pending', 'failed']) &
                      (t.nextRetryAt.isNull() |
                          t.nextRetryAt.isSmallerOrEqualValue(now)) &
                      t.attempts.isSmallerThanValue(maxAttempts),
                )
                ..orderBy([(t) => OrderingTerm.asc(t.capturedAt)])
                ..limit(limit))
              .get();

      final ids = due.map((row) => row.localUuid).toList();
      for (final submission in due) {
        await (db.update(
          db.gemSubmissions,
        )..where((t) => t.localUuid.equals(submission.localUuid))).write(
          GemSubmissionsCompanion(
            status: const Value('uploading'),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
      if (ids.isEmpty) return const <GemSubmission>[];
      // Re-read so callers see the claimed ('uploading') state.
      return (db.select(db.gemSubmissions)
            ..where((t) => t.localUuid.isIn(ids))
            ..orderBy([(t) => OrderingTerm.asc(t.capturedAt)]))
          .get();
    });
  }

  @override
  Future<List<GemPhotoLocal>> photosFor(String localUuid) =>
      (db.select(db.gemPhotosLocal)
            ..where((t) => t.localUuid.equals(localUuid))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get();

  @override
  Future<void> setUploadedKey(String photoId, String key) =>
      (db.update(db.gemPhotosLocal)..where((t) => t.id.equals(photoId))).write(
        GemPhotosLocalCompanion(uploadedKey: Value(key)),
      );

  @override
  Future<void> markSent(String localUuid, String serverId) =>
      (db.update(
        db.gemSubmissions,
      )..where((t) => t.localUuid.equals(localUuid))).write(
        GemSubmissionsCompanion(
          status: const Value('sent'),
          serverStatus: const Value('in_review'),
          serverId: Value(serverId),
          lastError: const Value(null),
          nextRetryAt: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );

  @override
  Future<void> markFailed(GemSubmission submission, String error) {
    final next = DateTime.now().add(
      retryDelayForAttempt(submission.attempts, random: _random),
    );
    return (db.update(
      db.gemSubmissions,
    )..where((t) => t.localUuid.equals(submission.localUuid))).write(
      GemSubmissionsCompanion(
        status: const Value('failed'),
        attempts: Value(submission.attempts + 1),
        nextRetryAt: Value(next),
        lastError: Value(error),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> markRejected(String localUuid, String message) =>
      (db.update(
        db.gemSubmissions,
      )..where((t) => t.localUuid.equals(localUuid))).write(
        GemSubmissionsCompanion(
          status: const Value('rejected_local'),
          lastError: Value(message),
          nextRetryAt: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Clears a failure so the user can immediately try again.
  Future<void> resetForRetry(String localUuid) =>
      (db.update(
        db.gemSubmissions,
      )..where((t) => t.localUuid.equals(localUuid))).write(
        GemSubmissionsCompanion(
          status: const Value('pending'),
          attempts: const Value(0),
          nextRetryAt: const Value(null),
          lastError: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Deletes the local JPEGs but keeps the status row so the editor's decision
  /// remains visible. File cleanup is best-effort.
  Future<void> deleteLocalPhotos(String localUuid) async {
    final photos = await photosFor(localUuid);
    if (photos.isEmpty) return;
    final storage = await _storageDirectory();
    for (final photo in photos) {
      try {
        final file = File(p.join(storage.path, photo.relPath));
        if (await file.exists()) await file.delete();
      } on Object {
        // A locked/missing file must not block the queue state.
      }
    }
  }

  /// Removes the queue row and its local JPEGs, including drafts that were
  /// never uploaded. Photo metadata is cascaded by the foreign key.
  Future<void> deleteSubmission(String localUuid) async {
    await deleteLocalPhotos(localUuid);
    await (db.delete(
      db.gemSubmissions,
    )..where((t) => t.localUuid.equals(localUuid))).go();
  }

  @override
  Future<void> applyServerStatuses(List<Map<String, dynamic>> items) async {
    for (final item in items) {
      final localUuid = item['localUuid']?.toString();
      if (localUuid == null || localUuid.isEmpty) continue;
      final serverStatus = item['status']?.toString();
      if (serverStatus == null || serverStatus.isEmpty) continue;
      final mappedStatus = mapServerStatus(serverStatus);
      await (db.update(
        db.gemSubmissions,
      )..where((t) => t.localUuid.equals(localUuid))).write(
        GemSubmissionsCompanion(
          serverStatus: Value(mappedStatus),
          serverNote: Value(item['reviewNote']?.toString()),
          serverId: Value(item['id']?.toString()),
        ),
      );
      // Once the editor has decided, the phone no longer needs the JPEG.
      if (mappedStatus == 'published' || mappedStatus == 'not_accepted') {
        await deleteLocalPhotos(localUuid);
      }
    }
  }

  static String mapServerStatus(String status) => switch (status) {
    'published' || 'approved' => 'published',
    'rejected' || 'needs_changes' || 'removed' => 'not_accepted',
    _ => 'in_review',
  };

  Stream<List<GemSubmission>> watchAll(String ownerUid) =>
      (db.select(db.gemSubmissions)
            ..where((t) => t.ownerUid.equals(ownerUid))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  Future<GemSubmission?> find(String localUuid) => (db.select(
    db.gemSubmissions,
  )..where((t) => t.localUuid.equals(localUuid))).getSingleOrNull();
}
