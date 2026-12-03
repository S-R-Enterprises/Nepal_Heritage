import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nepal_heritage/features/gems/application/location_onboarding.dart';
import 'package:nepal_heritage/features/gems/data/location_service.dart';

class _PermissionOnlyFacade implements GeolocatorFacade {
  LocationPermission permission = LocationPermission.denied;
  int requests = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return permission;
  }

  @override
  Stream<Position> positionStream(LocationSettings settings) =>
      const Stream<Position>.empty();

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('askOnce shows the dialog once and remembers the answer', () async {
    SharedPreferences.setMockInitialValues({});
    final facade = _PermissionOnlyFacade();
    final service = LocationService(facade: facade);
    final onboarding = LocationOnboarding(
      await SharedPreferences.getInstance(),
    );

    expect(onboarding.alreadyAsked, isFalse);
    expect(await onboarding.askOnce(service), LocationStatus.denied);
    expect(facade.requests, 1);
    expect(onboarding.alreadyAsked, isTrue);

    facade.permission = LocationPermission.whileInUse;
    expect(await onboarding.askOnce(service), LocationStatus.ready);
    expect(facade.requests, 1, reason: 'a later denial must not re-prompt');
    service.dispose();
  });

  test('an already-granted permission never shows a dialog', () async {
    SharedPreferences.setMockInitialValues({});
    final facade = _PermissionOnlyFacade()
      ..permission = LocationPermission.whileInUse;
    final service = LocationService(facade: facade);
    final onboarding = LocationOnboarding(
      await SharedPreferences.getInstance(),
    );

    expect(await onboarding.askOnce(service), LocationStatus.ready);
    expect(facade.requests, 0);
    service.dispose();
  });

  test(
    'Maybe later still hides the first-launch screen for this install',
    () async {
      SharedPreferences.setMockInitialValues({});
      final onboarding = LocationOnboarding(
        await SharedPreferences.getInstance(),
      );

      expect(onboarding.alreadyAsked, isFalse);
      await onboarding.skip();
      expect(onboarding.alreadyAsked, isTrue);
    },
  );
}
