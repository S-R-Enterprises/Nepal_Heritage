import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:nepal_heritage/core/network/convex_upload_client.dart';
import 'package:nepal_heritage/features/gems/application/capture_controller.dart';
import 'package:nepal_heritage/features/gems/application/providers.dart';
import 'package:nepal_heritage/features/gems/data/gallery_service.dart';
import 'package:nepal_heritage/features/gems/data/gems_api.dart';
import 'package:nepal_heritage/features/gems/data/models/captured_fix.dart';
import 'package:nepal_heritage/features/gems/data/queue_repository.dart';
import 'package:nepal_heritage/features/gems/data/sync_service.dart';
import 'package:nepal_heritage/features/gems/presentation/capture_preview_screen.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations.dart';

class _RecordingCaptureController extends CaptureController {
  _RecordingCaptureController(
    super.queue, {
    required this.onSend,
    required this.onDiscard,
  }) : super(currentUid: () => 'uid-1', scheduleSync: () async {});

  final void Function(CapturedShot shot) onSend;
  final void Function(CapturedShot shot) onDiscard;

  /// Set in the double-tap test so the first send stays in flight.
  Completer<void>? sendGate;
  int sends = 0;
  int discards = 0;

  @override
  Future<void> send(CapturedShot shot) async {
    sends++;
    onSend(shot);
    final gate = sendGate;
    if (gate != null) await gate.future;
  }

  @override
  Future<void> discard(CapturedShot shot) async {
    discards++;
    onDiscard(shot);
  }
}

class _CountingSync extends SyncService {
  _CountingSync(QueueRepository queue)
    : super(
        queue,
        GemsApi(Dio()),
        ConvexUploadClient(dio: Dio()),
        isOnline: () async => true,
        currentUid: () => null,
      );

  int runs = 0;

  @override
  Future<void> runOnce() async => runs++;
}

class _FakeGallery implements GalleryFacade {
  @override
  Future<bool> hasPermission({required bool toAlbum}) async => true;

  @override
  Future<bool> requestPermission({required bool toAlbum}) async => true;

  @override
  Future<void> putImage(String path, {String? album}) async {}
}

void main() {
  late AppDatabase db;
  late QueueRepository repo;
  late Directory dir;
  late CapturedShot shot;
  late _RecordingCaptureController capture;
  late _CountingSync sync;
  late _FakeGallery gallery;
  late GoRouter router;

  setUp(() async {
    db = AppDatabase.forTesting();
    repo = QueueRepository(db);
    dir = await Directory.systemTemp.createTemp('nh_preview_');
    final file = File('${dir.path}/shot.jpg');
    await file.writeAsBytes(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==',
      ),
    );
    shot = CapturedShot(
      id: '33333333-4444-4555-8666-777777777777',
      tempPath: file.path,
      fix: CapturedFix(
        lat: 27.7172,
        lng: 85.324,
        accuracyM: 14,
        capturedAt: DateTime.utc(2026, 1, 1, 12),
        isMocked: false,
      ),
    );
    capture = _RecordingCaptureController(
      repo,
      onSend: (_) {},
      onDiscard: (_) {},
    );
    sync = _CountingSync(repo);
    gallery = _FakeGallery();
    // The real preview is pushed from the camera screen, so keep a previous
    // page on the stack for context.pop() to return to.
    router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push('/preview'),
                child: const Text('open preview'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/preview',
          builder: (context, state) => CapturePreviewScreen(shot: shot),
        ),
      ],
    );
  });

  tearDown(() async {
    router.dispose();
    db.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> pumpPreview(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          captureControllerProvider.overrideWith(
            (ref) => Future.value(capture),
          ),
          syncServiceProvider.overrideWith((ref) => Future.value(sync)),
          galleryServiceProvider.overrideWithValue(
            GalleryService(facade: gallery),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open preview'));
    await tester.pumpAndSettle();
  }

  testWidgets('Send queues once, starts sync and returns to the camera', (
    tester,
  ) async {
    await pumpPreview(tester);

    expect(find.textContaining('Location saved'), findsNothing);
    expect(find.textContaining('±14 m'), findsNothing);
    await tester.tap(find.text('Send to Hidden Gems'));
    await tester.pumpAndSettle();

    expect(capture.sends, 1);
    expect(sync.runs, 1);
    expect(find.text('open preview'), findsOneWidget);
  });

  testWidgets('a double tap on Send cannot queue the photo twice', (
    tester,
  ) async {
    await pumpPreview(tester);
    capture.sendGate = Completer<void>();

    final button = find.text('Send to Hidden Gems');
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    expect(capture.sends, 1);

    capture.sendGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('Save and Send are independent', (tester) async {
    await pumpPreview(tester);

    await tester.tap(find.text('Save to phone'));
    await tester.pumpAndSettle();
    expect(find.text('Save to phone'), findsNothing);
    expect(capture.sends, 0);

    await tester.tap(find.text('Send to Hidden Gems'));
    await tester.pumpAndSettle();
    expect(capture.sends, 1);
  });

  testWidgets('closing an unsaved photo asks before discarding', (
    tester,
  ) async {
    await pumpPreview(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(capture.discards, 0);
    expect(find.text('Discard this photo?'), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(capture.discards, 1);
    expect(find.text('open preview'), findsOneWidget);
  });

  testWidgets('closing a saved photo does not ask again', (tester) async {
    await pumpPreview(tester);
    await tester.tap(find.text('Save to phone'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this photo?'), findsNothing);
    expect(capture.discards, 1);
    expect(find.text('open preview'), findsOneWidget);
  });
}
