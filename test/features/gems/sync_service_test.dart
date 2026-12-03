import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nepal_heritage/core/network/api_exception.dart';
import 'package:nepal_heritage/core/network/convex_upload_client.dart';
import 'package:nepal_heritage/features/gems/data/gems_api.dart';
import 'package:nepal_heritage/features/gems/data/queue_repository.dart';
import 'package:nepal_heritage/features/gems/data/sync_service.dart';

class FakeQueue implements SyncQueue {
  List<GemSubmission> due = [];
  final List<GemPhotoLocal> photos = [];
  final List<String> uploadedKeys = [];
  final List<String> sent = [];
  final List<String> failed = [];
  final List<String> rejected = [];
  List<Map<String, dynamic>> appliedStatuses = [];
  int claims = 0;

  @override
  Future<List<GemSubmission>> claimDue({
    required String ownerUid,
    int limit = 3,
  }) async {
    claims++;
    final result = due.take(limit).toList();
    due = due.skip(limit).toList();
    return result;
  }

  @override
  Future<List<GemPhotoLocal>> photosFor(String localUuid) async =>
      photos.where((photo) => photo.localUuid == localUuid).toList();

  @override
  Future<void> setUploadedKey(String photoId, String key) async {
    uploadedKeys.add(key);
    final index = photos.indexWhere((photo) => photo.id == photoId);
    if (index != -1) {
      photos[index] = GemPhotoLocal(
        id: photoId,
        localUuid: photos[index].localUuid,
        position: photos[index].position,
        relPath: photos[index].relPath,
        bytes: photos[index].bytes,
        uploadedKey: key,
      );
    }
  }

  @override
  Future<void> markSent(String localUuid, String serverId) async =>
      sent.add('$localUuid:$serverId');

  @override
  Future<void> markFailed(GemSubmission submission, String error) async =>
      failed.add(submission.localUuid);

  @override
  Future<void> markRejected(String localUuid, String message) async =>
      rejected.add(localUuid);

  @override
  Future<void> applyServerStatuses(List<Map<String, dynamic>> items) async =>
      appliedStatuses = items;
}

class FakeUploader extends ConvexUploadClient {
  FakeUploader() : super(dio: Dio());

  int uploads = 0;
  int failuresRemaining = 0;

  @override
  Future<ConvexUploadResult> uploadImage({
    required List<int> bytes,
    required String contentType,
  }) async {
    uploads++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw const ConvexUploadException('temporary upload failure');
    }
    return ConvexUploadResult(
      storageId: 'storage-1',
      url: 'https://convex.test/storage-1',
      contentType: contentType,
      size: bytes.length,
    );
  }
}

class FakeApi extends GemsApi {
  FakeApi() : super(Dio());

  final List<UploadSlot> slots = [];
  final List<String> putPaths = [];
  int uploadRequests = 0;
  int remainingExpirations = 0;
  GemCreateResult createResult = const GemCreateResult(
    statusCode: 201,
    id: 'server-1',
  );
  Map<String, dynamic>? lastBody;
  String? lastIdempotencyKey;
  List<Map<String, dynamic>> mineItems = [];

  @override
  Future<List<UploadSlot>> requestUploads(String localUuid, int count) async {
    uploadRequests++;
    return slots.take(count).toList();
  }

  @override
  Future<void> putPhoto(UploadSlot slot, File file) async {
    putPaths.add(file.path);
    if (!await file.exists()) throw FileSystemException('missing', file.path);
    if (remainingExpirations > 0) {
      remainingExpirations--;
      throw const SignedUrlExpiredException();
    }
  }

  @override
  Future<GemCreateResult> createGem(
    String localUuid,
    Map<String, dynamic> body,
  ) async {
    lastBody = body;
    lastIdempotencyKey = localUuid;
    return createResult;
  }

  @override
  Future<List<Map<String, dynamic>>> mine() async => mineItems;
}

void main() {
  late FakeQueue queue;
  late FakeApi api;
  late FakeUploader uploader;
  late Directory dir;
  late GemSubmission submission;
  bool online = true;
  String? uid = 'uid-1';

  setUp(() async {
    queue = FakeQueue();
    api = FakeApi();
    uploader = FakeUploader();
    dir = await Directory.systemTemp.createTemp('gem-sync-test');
    await Directory(p.join(dir.path, 'gems', 'u1')).create(recursive: true);
    await File(p.join(dir.path, 'gems', 'u1', 'photo_1.jpg'))
        .writeAsBytes(List<int>.filled(8, 1));

    submission = GemSubmission(
      localUuid: 'u1',
      ownerUid: 'uid-1',
      status: 'pending',
      lat: 27.7,
      lng: 85.3,
      accuracyM: 12,
      capturedAt: DateTime.utc(2026, 1, 1, 12),
      isMocked: false,
      adjLat: 27.71,
      adjLng: 85.31,
      source: 'camera_adjusted',
      isSacred: true,
      attempts: 0,
      createdAt: DateTime.utc(2026, 1, 1, 12),
      updatedAt: DateTime.utc(2026, 1, 1, 12),
      name: 'Hidden courtyard',
      category: 'temple',
      note: 'Worth a visit',
    );
    queue.photos.add(
      const GemPhotoLocal(
        id: 'u1-1',
        localUuid: 'u1',
        position: 1,
        relPath: 'gems/u1/photo_1.jpg',
        bytes: 8,
      ),
    );
    queue.due = [submission];
    online = true;
    uid = 'uid-1';
  });

  tearDown(() async {
    api.close();
    uploader.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  SyncService build() => SyncService(
    queue,
    api,
    uploader,
    isOnline: () async => online,
    currentUid: () => uid,
    documentsDirectory: () async => dir,
  );

  test('does nothing while offline or signed out', () async {
    online = false;
    await build().runOnce();
    expect(queue.claims, 0);

    online = true;
    uid = null;
    await build().runOnce();
    expect(queue.claims, 0);
  });

  test(
    'uploads the photo then creates the gem with the shared contract',
    () async {
      await build().runOnce();

      expect(uploader.uploads, 1);
      expect(queue.uploadedKeys, ['https://convex.test/storage-1']);
      expect(queue.sent, ['u1:server-1']);

      final body = api.lastBody!;
      expect(body['localUuid'], 'u1');
      expect(body['latitude'], 27.71);
      expect(body['longitude'], 85.31);
      expect(body['originalLatitude'], 27.7);
      expect(body['originalLongitude'], 85.3);
      expect(body['accuracyM'], 12);
      expect(body['capturedAt'], '2026-01-01T12:00:00.000Z');
      expect(body['isMocked'], false);
      expect(body['isSacred'], true);
      expect(body['source'], 'camera_adjusted');
      expect(body['photos'], ['https://convex.test/storage-1']);
      expect(body['description'], 'Worth a visit');
      expect(api.lastIdempotencyKey, 'u1');
    },
  );

  test('a 409 is treated as a successful idempotent send', () async {
    api.createResult = const GemCreateResult(statusCode: 409, id: 'server-1');
    await build().runOnce();
    expect(queue.sent, ['u1:server-1']);
    expect(queue.failed, isEmpty);
    expect(queue.rejected, isEmpty);
  });

  test('4xx errors reject locally, while 408 and 429 back off', () async {
    api.createResult = const GemCreateResult(
      statusCode: 422,
      message: 'bad gem',
    );
    await build().runOnce();
    expect(queue.rejected, ['u1']);

    queue.rejected.clear();
    queue.due = [submission];
    api.createResult = const GemCreateResult(statusCode: 429);
    await build().runOnce();
    expect(queue.failed, ['u1']);
  });

  test('a failed upload is retried on the next run', () async {
    uploader.failuresRemaining = 1;
    await build().runOnce();

    expect(uploader.uploads, 1);
    expect(queue.uploadedKeys, isEmpty);
    expect(queue.failed, ['u1']);

    queue.due = [submission];
    await build().runOnce();
    expect(uploader.uploads, 2);
    expect(queue.uploadedKeys, ['https://convex.test/storage-1']);
    expect(queue.sent, ['u1:server-1']);
  });

  test('a retry skips photos that were already uploaded', () async {
    queue.photos[0] = const GemPhotoLocal(
      id: 'u1-1',
      localUuid: 'u1',
      position: 1,
      relPath: 'gems/u1/photo_1.jpg',
      bytes: 8,
      uploadedKey: 'https://convex.test/storage-1',
    );
    await build().runOnce();
    expect(uploader.uploads, 0);
    expect(api.lastBody!['photos'], ['https://convex.test/storage-1']);
    expect(queue.sent, ['u1:server-1']);
  });

  test('refreshStatuses merges editor decisions from /gems/mine', () async {
    api.mineItems = [
      {'localUuid': 'u1', 'status': 'approved', 'id': 'server-1'},
    ];
    await build().refreshStatuses();
    expect(queue.appliedStatuses, api.mineItems);
  });

  test('describeSyncError exposes the code and validation field', () {
    final error = ApiException(
      code: 'VALIDATION_ERROR',
      message: 'Check the request and try again.',
      statusCode: 400,
      details: {
        'fieldErrors': {
          'latitude': ['outside_nepal'],
        },
      },
    );

    expect(
      describeSyncError(error),
      'VALIDATION_ERROR: latitude outside_nepal',
    );
  });
}
