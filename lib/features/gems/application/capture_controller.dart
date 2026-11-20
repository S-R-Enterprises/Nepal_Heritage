import 'dart:io';

import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../data/local/database_provider.dart';
import '../data/models/captured_fix.dart';
import '../data/queue_repository.dart';

/// Saves the photo and GPS fix to the local queue before any network call.
class CaptureController {
  CaptureController(
    this._queue, {
    String Function()? currentUid,
    Future<Directory> Function()? storageDirectory,
  })  : _currentUid = currentUid ?? _defaultUid,
        _storageDirectory = storageDirectory ?? gemStorageDirectory;

  final QueueRepository _queue;
  final String Function() _currentUid;
  final Future<Directory> Function() _storageDirectory;

  static String _defaultUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Sign in before capturing a gem');
    }
    return uid;
  }

  /// Takes one camera photo, compresses it with EXIF removed, copies it into
  /// app-private storage and writes (or extends) the draft row.
  ///
  /// Pass [localUuid] to attach photos 2 and 3 to the same gem.
  Future<String> capture({
    required CameraController camera,
    required CapturedFix fix,
    String? localUuid,
    int? position,
  }) async {
    final id = localUuid ?? const Uuid().v4();
    final nextPosition = position ?? (await _queue.photosFor(id)).length + 1;
    if (nextPosition < 1 || nextPosition > 3) {
      throw StateError('A gem can have at most three photos');
    }

    final XFile shot = await camera.takePicture();
    final relativePath = p.join('gems', id, 'photo_$nextPosition.jpg');
    try {
      final storage = await _storageDirectory();
      final dir = Directory(p.join(storage.path, id))..createSync(recursive: true);
      final target = p.join(dir.path, 'photo_$nextPosition.jpg');
      final compressed = await FlutterImageCompress.compressAndGetFile(
        shot.path,
        target,
        minWidth: 1600,
        minHeight: 1600,
        quality: 82,
        keepExif: false,
        format: CompressFormat.jpeg,
      );
      if (compressed == null) {
        throw StateError('Could not compress the photo');
      }
      final bytes = await File(target).length();
      if (localUuid == null) {
        await _queue.createDraft(
          localUuid: id,
          ownerUid: _currentUid(),
          photoRelPath: relativePath,
          photoBytes: bytes,
          fix: fix,
        );
      } else {
        await _queue.addPhoto(
          localUuid: id,
          position: nextPosition,
          relPath: relativePath,
          bytes: bytes,
        );
      }
      return id;
    } finally {
      // Never leave a picture in the camera's temporary folder.
      try {
        final temp = File(shot.path);
        if (await temp.exists()) await temp.delete();
      } on Object {
        // Temporary-file cleanup is best-effort.
      }
    }
  }
}
