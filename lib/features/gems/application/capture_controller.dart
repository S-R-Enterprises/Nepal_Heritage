import 'dart:io';

import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/background/background_sync.dart';
import '../data/local/database_provider.dart';
import '../data/models/captured_fix.dart';
import '../data/queue_repository.dart';

/// A photo that has been taken but not sent or discarded yet. It lives only in
/// the app cache until the user chooses Send.
class CapturedShot {
  const CapturedShot({
    required this.id,
    required this.tempPath,
    required this.fix,
  });

  final String id;
  final String tempPath;
  final CapturedFix fix;
}

/// Splits capture from queueing: the shutter only writes a temporary JPEG,
/// and Send moves it into permanent app storage before any network work.
class CaptureController {
  CaptureController(
    this._queue, {
    String Function()? currentUid,
    Future<Directory> Function()? storageDirectory,
    Future<Directory> Function()? cacheDirectory,
    Future<void> Function()? scheduleSync,
  }) : _currentUid = currentUid ?? _defaultUid,
       _storageDirectory = storageDirectory ?? gemStorageDirectory,
       _cacheDirectory = cacheDirectory ?? getTemporaryDirectory,
       _scheduleSync = scheduleSync ?? scheduleGemSyncNow;

  final QueueRepository _queue;
  final String Function() _currentUid;
  final Future<Directory> Function() _storageDirectory;
  final Future<Directory> Function() _cacheDirectory;
  final Future<void> Function() _scheduleSync;

  static String _defaultUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Sign in before capturing a gem');
    }
    return uid;
  }

  /// Shutter pressed. The returned photo has no EXIF data and is not queued.
  Future<CapturedShot> capture({
    required CameraController camera,
    required CapturedFix fix,
  }) async {
    final shot = await camera.takePicture();
    final id = const Uuid().v4();
    try {
      final cache = await _cacheDirectory();
      final target = p.join(cache.path, 'shot_$id.jpg');
      // Keep the full 1080p frame here and let the server do the single
      // 1600px, quality-82 re-encode. Downscaling twice (client then server)
      // was the main reason submitted photos looked soft.
      final compressed = await FlutterImageCompress.compressAndGetFile(
        shot.path,
        target,
        minWidth: 2560,
        minHeight: 2560,
        quality: 92,
        keepExif: false,
        format: CompressFormat.jpeg,
      );
      if (compressed == null) {
        throw StateError('Could not compress the photo');
      }
      return CapturedShot(id: id, tempPath: compressed.path, fix: fix);
    } finally {
      await _delete(shot.path);
    }
  }

  /// Send to Hidden Gems. Works offline and takes no user-typed details.
  Future<void> send(CapturedShot shot) async {
    final storage = await _storageDirectory();
    // storage.path already ends in 'gems/' (gemStorageDirectory), so do not
    // prefix relativePath with 'gems/' again — that would create a double
    // 'gems/gems/' directory and the sync service would never find the file.
    final relativePath = p.join(shot.id, 'photo_1.jpg');
    final destination = File(p.join(storage.path, relativePath));
    await destination.parent.create(recursive: true);
    await File(shot.tempPath).copy(destination.path);

    try {
      final bytes = await destination.length();
      await _queue.createDraft(
        localUuid: shot.id,
        ownerUid: _currentUid(),
        photoRelPath: relativePath,
        photoBytes: bytes,
        fix: shot.fix,
      );
      await _queue.markPending(shot.id);
    } on Object {
      // A failed queue write must not leave an unreferenced photo behind.
      await _delete(destination.path);
      rethrow;
    }

    await _delete(shot.tempPath);
    await _scheduleSync();
  }

  Future<void> discard(CapturedShot shot) => _delete(shot.tempPath);

  Future<void> _delete(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on Object {
      // Temporary-file cleanup is best-effort.
    }
  }
}
