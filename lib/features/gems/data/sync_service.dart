import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/network/api_exception.dart';
import 'gems_api.dart';
import 'queue_repository.dart';

/// Keeps the server's code and first validation field in the local row so the
/// user can see why a gem did not reach the database.
String describeSyncError(Object error) {
  if (error is! ApiException) return error.toString();
  final details = error.details;
  final fieldErrors = details?['fieldErrors'];
  if (fieldErrors is Map && fieldErrors.isNotEmpty) {
    final entry = fieldErrors.entries.first;
    final value = entry.value;
    final reason = value is List ? value.join(', ') : value.toString();
    return '${error.code}: ${entry.key} $reason';
  }
  return '${error.code}: ${error.message}';
}

/// Drains the local queue. Every trigger (save, connectivity, app resume and
/// Workmanager) calls the same [runOnce], so behaviour is identical everywhere.
class SyncService {
  SyncService(
    this._queue,
    this._api, {
    Future<bool> Function()? isOnline,
    String? Function()? currentUid,
    Future<Directory> Function()? documentsDirectory,
  })  : _isOnline = isOnline ?? _defaultOnlineCheck,
        _currentUid = currentUid ?? _defaultCurrentUid,
        _documentsDirectory = documentsDirectory ?? getApplicationDocumentsDirectory;

  final SyncQueue _queue;
  final GemsApi _api;
  final Future<bool> Function() _isOnline;
  final String? Function() _currentUid;
  final Future<Directory> Function() _documentsDirectory;

  bool _running = false;

  static Future<bool> _defaultOnlineCheck() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return !results.contains(ConnectivityResult.none);
    } on Object {
      // If the platform check is unavailable, let the API decide.
      return true;
    }
  }

  static String? _defaultCurrentUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } on Object {
      // Firebase is not configured on this build.
      return null;
    }
  }

  Future<void> runOnce() async {
    if (_running) {
      debugPrint('[gem-sync] skipped: a sync is already running');
      return;
    }
    _running = true;
    try {
      final uid = _currentUid();
      if (uid == null || uid.isEmpty) {
        debugPrint('[gem-sync] skipped: no signed-in user');
        return;
      }
      if (!await _isOnline()) {
        debugPrint('[gem-sync] skipped: device reports no connection');
        return;
      }
      debugPrint('[gem-sync] start uid=${uid.substring(0, uid.length < 6 ? uid.length : 6)}');

      // Bounded so a misbehaving server can never spin this loop forever.
      for (var batchNumber = 0; batchNumber < 20; batchNumber++) {
        final batch = await _queue.claimDue(ownerUid: uid, limit: 3);
        if (batch.isEmpty) break;
        debugPrint('[gem-sync] batch $batchNumber: ${batch.length} submission(s)');
        for (final submission in batch) {
          await _sendOne(submission);
        }
      }
    } finally {
      await refreshStatuses();
      _running = false;
    }
  }

  /// Copies editor decisions from GET /gems/mine into the local rows. Safe to
  /// call on its own from the "My submissions" refresh button.
  Future<void> refreshStatuses() async {
    final uid = _currentUid();
    if (uid == null || uid.isEmpty) return;
    try {
      final items = await _api.mine();
      await _queue.applyServerStatuses(items);
    } on Object {
      // Status refresh is best-effort; queued uploads must not be blocked.
    }
  }

  Future<void> _sendOne(GemSubmission submission) async {
    try {
      final photos = await _queue.photosFor(submission.localUuid);
      final todo = photos.where((photo) => photo.uploadedKey == null).toList();
      if (todo.isNotEmpty) {
        final docs = await _documentsDirectory();
        var pending = todo;
        // Signed URLs last 15 minutes. If a slow upload outlives that window,
        // renew the slots and retry only the photos that were not stored yet.
        for (var attempt = 0; attempt < 3 && pending.isNotEmpty; attempt++) {
          debugPrint('[gem-sync] requesting ${pending.length} slot(s)');
          final slots = await _api.requestUploads(
            submission.localUuid,
            pending.length,
          );
          if (slots.length < pending.length) {
            throw StateError('Server returned too few upload slots');
          }
          final expired = <GemPhotoLocal>[];
          for (var i = 0; i < pending.length; i++) {
            final photo = pending[i];
            final file = File(p.join(docs.path, photo.relPath));
            if (!await file.exists()) {
              throw FileSystemException('Photo missing', file.path);
            }
            try {
              await _api.putPhoto(slots[i], file);
              // Persist after each photo: a drop during photo 2 of 3 must not
              // re-upload photo 1.
              await _queue.setUploadedKey(photo.id, slots[i].key);
            } on SignedUrlExpiredException {
              expired.add(photo);
            }
          }
          pending = expired;
        }
        if (pending.isNotEmpty) {
          throw StateError('Signed upload URLs kept expiring before completion');
        }
      }

      final stored = (await _queue.photosFor(submission.localUuid))
          .where((photo) => photo.uploadedKey != null)
          .map((photo) => photo.uploadedKey!)
          .toList();
      // Old queued rows may still hold S3 keys; keep accepting them so a
      // pending submission is not lost during the storage change.
      final urls = stored.where((value) => value.startsWith('https://')).toList();
      final keys = stored.where((value) => !value.startsWith('https://')).toList();
      if (urls.isEmpty && keys.isEmpty) {
        throw StateError('No uploaded photos for this gem');
      }

      final body = <String, dynamic>{
        'localUuid': submission.localUuid,
        'latitude': submission.lat,
        'longitude': submission.lng,
        'accuracyM': submission.accuracyM,
        'capturedAt': submission.capturedAt.toUtc().toIso8601String(),
        'isMocked': submission.isMocked,
        'isSacred': submission.isSacred,
        'source': submission.source,
        if (urls.isNotEmpty) 'photos': urls,
        if (keys.isNotEmpty) 'photoKeys': keys,
        if (submission.name != null && submission.name!.isNotEmpty)
          'name': submission.name,
        if (submission.category != null && submission.category!.isNotEmpty)
          'category': submission.category,
        if (submission.note != null && submission.note!.isNotEmpty)
          'description': submission.note,
        // Always send the untouched GPS fix here; latitude/longitude above
        // carry the (possibly adjusted) submitted position.
        'originalLatitude': submission.lat,
        'originalLongitude': submission.lng,
      };
      if (submission.adjLat != null && submission.adjLng != null) {
        body['latitude'] = submission.adjLat;
        body['longitude'] = submission.adjLng;
      }

      final result = await _api.createGem(submission.localUuid, body);
      if (result.isAccepted) {
        debugPrint('[gem-sync] sent ${submission.localUuid} server=${result.id}');
        await _queue.markSent(
          submission.localUuid,
          result.id ?? submission.serverId ?? submission.localUuid,
        );
      } else if ([408, 429].contains(result.statusCode)) {
        debugPrint('[gem-sync] backoff ${submission.localUuid}: HTTP ${result.statusCode}');
        await _queue.markFailed(submission, 'HTTP ${result.statusCode}');
      } else {
        debugPrint(
          '[gem-sync] rejected ${submission.localUuid}: '
          'HTTP ${result.statusCode} ${result.message ?? ''}',
        );
        await _queue.markRejected(
          submission.localUuid,
          result.message ?? 'HTTP ${result.statusCode}',
        );
      }
    } on Object catch (error) {
      final message = describeSyncError(error);
      debugPrint('[gem-sync] failed ${submission.localUuid}: $message');
      await _queue.markFailed(submission, message);
    }
  }
}
