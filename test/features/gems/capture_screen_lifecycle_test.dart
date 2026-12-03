import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:nepal_heritage/features/gems/application/providers.dart';
import 'package:nepal_heritage/features/gems/data/location_service.dart';
import 'package:nepal_heritage/features/gems/presentation/capture_screen.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations.dart';

class _Facade implements GeolocatorFacade {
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
  _SpyLocationService() : super(facade: _Facade());

  int checks = 0;
  int starts = 0;
  int stops = 0;

  @override
  Future<LocationStatus> checkStatus() async {
    checks++;
    return super.checkStatus();
  }

  @override
  void start() {
    starts++;
    super.start();
  }

  @override
  void stop() {
    stops++;
    super.stop();
  }
}

class _CaptureHost extends StatefulWidget {
  const _CaptureHost({this.prewarm = false});

  final bool prewarm;

  @override
  State<_CaptureHost> createState() => _CaptureHostState();
}

class _CaptureHostState extends State<_CaptureHost> {
  bool _active = false;
  late bool _prewarm = widget.prewarm;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextButton(
        onPressed: () => setState(() => _active = !_active),
        child: Text(_active ? 'deactivate' : 'activate'),
      ),
      TextButton(
        onPressed: () => setState(() => _prewarm = !_prewarm),
        child: Text(_prewarm ? 'cool' : 'warm'),
      ),
      Expanded(
        child: CaptureScreen(active: _active, prewarm: _prewarm),
      ),
    ],
  );
}

Widget _app(_SpyLocationService location, Widget child) {
  return ProviderScope(
    overrides: [locationServiceProvider.overrideWithValue(location)],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('camera checks location only while the pager marks it active', (
    tester,
  ) async {
    final location = _SpyLocationService();
    addTearDown(location.dispose);
    await tester.pumpWidget(_app(location, const _CaptureHost()));
    await tester.pumpAndSettle();

    expect(location.checks, 0);
    expect(location.starts, 0);

    await tester.tap(find.text('activate'));
    await tester.pumpAndSettle();

    expect(location.checks, 1);
    expect(location.stops, greaterThanOrEqualTo(1));

    await tester.tap(find.text('deactivate'));
    await tester.pumpAndSettle();

    expect(location.stops, greaterThanOrEqualTo(2));

    await tester.tap(find.text('activate'));
    await tester.pumpAndSettle();

    expect(location.checks, 2);
  });

  testWidgets('prewarm checks status before the camera page is active', (
    tester,
  ) async {
    final location = _SpyLocationService();
    addTearDown(location.dispose);
    await tester.pumpWidget(_app(location, const _CaptureHost(prewarm: true)));
    await tester.pumpAndSettle();

    expect(location.checks, 1);
    expect(location.starts, 0, reason: 'GPS waits for the camera page');
  });

  testWidgets('prewarm can start after mount, before the camera is active', (
    tester,
  ) async {
    final location = _SpyLocationService();
    addTearDown(location.dispose);
    await tester.pumpWidget(_app(location, const _CaptureHost()));
    await tester.pumpAndSettle();

    expect(location.checks, 0);

    await tester.tap(find.text('warm'));
    await tester.pumpAndSettle();

    expect(location.checks, 1);
    expect(location.starts, 0, reason: 'GPS waits for the camera page');
  });
}
