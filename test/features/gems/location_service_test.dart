import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:nepal_heritage/features/gems/data/location_service.dart';

Position fixAt(DateTime timestamp, double accuracy,
        {double lat = 27.7172, bool isMocked = false}) =>
    Position(
      latitude: lat,
      longitude: 85.3240,
      timestamp: timestamp,
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
      isMocked: isMocked,
    );

class FakeFacade implements GeolocatorFacade {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.always;
  final StreamController<Position> positions =
      StreamController<Position>.broadcast();
  bool openedAppSettings = false;
  bool openedLocationSettings = false;
  int permissionRequests = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    permissionRequests++;
    return permission;
  }

  @override
  Stream<Position> positionStream(LocationSettings settings) => positions.stream;

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }
}

void main() {
  late FakeFacade facade;
  late DateTime now;
  late LocationService service;

  setUp(() {
    facade = FakeFacade();
    now = DateTime.utc(2026, 1, 1, 12);
    service = LocationService(facade: facade, now: () => now);
    service.start();
  });

  tearDown(() => service.dispose());

  Future<void> emit(Position position) async {
    facade.positions.add(position);
    await pumpEventQueue();
  }

  test('accuracy of 15 m or less is green and enables the shutter', () async {
    await emit(fixAt(now, 14));
    expect(service.isGoodEnough, isTrue);
    expect(service.isGreen, isTrue);
    expect(service.snapshotForShutter(), isNotNull);
  });

  test('accuracy between 15 m and 30 m enables the shutter but is not green',
      () async {
    await emit(fixAt(now, 22));
    expect(service.isGoodEnough, isTrue);
    expect(service.isGreen, isFalse);
  });

  test('accuracy worse than 30 m does not enable the shutter', () async {
    await emit(fixAt(now, 41));
    expect(service.isGoodEnough, isFalse);
    expect(service.isGreen, isFalse);
  });

  test('keeps the most accurate fix from the last ten seconds', () async {
    await emit(fixAt(now, 48, lat: 27.1));
    await emit(fixAt(now, 9, lat: 27.2));
    await emit(fixAt(now, 25, lat: 27.3));
    expect(service.current!.accuracyM, 9);
    expect(service.current!.lat, 27.2);
  });

  test('drops a fix once it is older than the ten second window', () async {
    await emit(fixAt(now, 8, lat: 27.1));
    now = now.add(const Duration(seconds: 11));
    await emit(fixAt(now, 19, lat: 27.2));
    expect(service.current!.accuracyM, 19);
    expect(service.current!.lat, 27.2);
  });

  test('rejects a shutter snapshot when the best fix is over 20 s old',
      () async {
    await emit(fixAt(now, 8));
    now = now.add(const Duration(seconds: 21));
    expect(service.snapshotForShutter(), isNull);
  });

  test('carries the mocked flag through to the captured fix', () async {
    await emit(fixAt(now, 8, isMocked: true));
    expect(service.snapshotForShutter()!.isMocked, isTrue);
  });

  test('checkStatus never shows a system dialog', () async {
    facade.permission = LocationPermission.denied;
    expect(await service.checkStatus(), LocationStatus.denied);
    expect(facade.permissionRequests, 0);

    facade.serviceEnabled = false;
    expect(await service.checkStatus(), LocationStatus.serviceOff);
    expect(facade.permissionRequests, 0);
  });

  test('requestPermission is explicit and re-reads the final status', () async {
    facade.permission = LocationPermission.denied;
    expect(await service.requestPermission(), LocationStatus.denied);
    expect(facade.permissionRequests, 1);

    facade.permission = LocationPermission.whileInUse;
    expect(await service.requestPermission(), LocationStatus.ready);
    expect(facade.permissionRequests, 2);
  });

  test('ensurePermission reports service off, denial and readiness', () async {
    facade.serviceEnabled = false;
    expect(await service.ensurePermission(), LocationStatus.serviceOff);
    await service.openSettings(LocationStatus.serviceOff);
    expect(facade.openedLocationSettings, isTrue);

    facade.serviceEnabled = true;
    facade.permission = LocationPermission.deniedForever;
    expect(await service.ensurePermission(), LocationStatus.deniedForever);
    await service.openSettings(LocationStatus.deniedForever);
    expect(facade.openedAppSettings, isTrue);

    facade.permission = LocationPermission.whileInUse;
    expect(await service.ensurePermission(), LocationStatus.ready);
  });
}
