import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:nepal_heritage/features/gems/application/providers.dart';
import 'package:nepal_heritage/features/gems/data/location_service.dart';
import 'package:nepal_heritage/features/gems/data/queue_repository.dart';
import 'package:nepal_heritage/features/gems/presentation/gems_pager.dart';
import 'package:nepal_heritage/features/gems/presentation/memories_screen.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations.dart';

class _DeniedFacade implements GeolocatorFacade {
  @override
  Future<bool> isLocationServiceEnabled() async => false;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;

  @override
  Future<LocationPermission> requestPermission() async =>
      LocationPermission.denied;

  @override
  Stream<Position> positionStream(LocationSettings settings) =>
      const Stream<Position>.empty();

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _SpyLocationService extends LocationService {
  _SpyLocationService() : super(facade: _DeniedFacade());

  int checks = 0;

  @override
  Future<LocationStatus> checkStatus() {
    checks++;
    return super.checkStatus();
  }
}

Widget _harness() {
  return ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Consumer(
              builder: (context, ref, _) =>
                  Text('nav:${ref.watch(showBottomNavProvider)}'),
            ),
            Expanded(
              child: GemsPager(
                discoverBuilder: (openCamera) => Center(
                  child: TextButton(
                    onPressed: openCamera,
                    child: const Text('open camera'),
                  ),
                ),
                cameraBuilder: (active, openMemories, backToDiscover) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(active ? 'camera active' : 'camera inactive'),
                      TextButton(
                        onPressed: openMemories,
                        child: const Text('open memories'),
                      ),
                      TextButton(
                        onPressed: backToDiscover,
                        child: const Text('back to discover'),
                      ),
                    ],
                  ),
                ),
                memoriesBuilder: (backToCamera) => Center(
                  child: TextButton(
                    onPressed: backToCamera,
                    child: const Text('back to camera'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

GemSubmission _row({
  required String status,
  String? serverId,
  String? serverStatus,
}) {
  return GemSubmission(
    localUuid: 'local-1',
    ownerUid: 'uid-1',
    status: status,
    serverId: serverId,
    serverStatus: serverStatus,
    lat: 27.7172,
    lng: 85.324,
    accuracyM: 12,
    capturedAt: DateTime.utc(2026, 11, 30, 12),
    isMocked: false,
    source: 'camera',
    isSacred: false,
    attempts: 0,
    createdAt: DateTime.utc(2026, 11, 30, 12),
    updatedAt: DateTime.utc(2026, 11, 30, 12),
  );
}

void main() {
  testWidgets('pager hides the bottom nav on camera and Memories pages', (
    tester,
  ) async {
    await tester.pumpWidget(_harness());
    await tester.pumpAndSettle();

    expect(find.text('nav:true'), findsOneWidget);

    await tester.tap(find.text('open camera'));
    await tester.pumpAndSettle();

    expect(find.text('nav:false'), findsOneWidget);
    expect(find.text('camera active'), findsOneWidget);

    await tester.tap(find.text('open memories'));
    await tester.pumpAndSettle();

    expect(find.text('nav:false'), findsOneWidget);
    expect(find.text('back to camera'), findsOneWidget);
    expect(find.text('camera active'), findsNothing);

    await tester.tap(find.text('back to camera'));
    await tester.pumpAndSettle();

    expect(find.text('nav:false'), findsOneWidget);
    expect(find.text('camera active'), findsOneWidget);

    await tester.tap(find.text('back to discover'));
    await tester.pumpAndSettle();

    expect(find.text('nav:true'), findsOneWidget);
  });

  testWidgets('entering Gems does not open the camera until the user asks', (
    tester,
  ) async {
    final location = _SpyLocationService();
    addTearDown(location.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [locationServiceProvider.overrideWithValue(location)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GemsPager(
              discoverBuilder: (openCamera) => Center(
                child: TextButton(
                  onPressed: openCamera,
                  child: const Text('open camera'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('open camera'), findsOneWidget);
    expect(
      location.checks,
      0,
      reason: 'the Gems tab must render without waiting for the camera',
    );

    await tester.tap(find.text('open camera'));
    await tester.pumpAndSettle();

    expect(
      location.checks,
      greaterThanOrEqualTo(1),
      reason: 'the camera warms once the user asks',
    );
  });

  test('memory actions follow the local/server status split', () {
    final pendingLocal = _row(status: 'pending');
    expect(memoryCanSendNow(pendingLocal), isTrue);
    expect(memoryCanDeleteLocally(pendingLocal), isTrue);
    expect(memoryCanWithdraw(pendingLocal), isFalse);

    final inReview = _row(
      status: 'sent',
      serverId: '42',
      serverStatus: 'in_review',
    );
    expect(memoryCanSendNow(inReview), isFalse);
    expect(memoryCanDeleteLocally(inReview), isFalse);
    expect(memoryCanWithdraw(inReview), isTrue);

    final uploading = _row(status: 'uploading');
    expect(memoryCanDeleteLocally(uploading), isFalse);
  });
}
