import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'models/captured_fix.dart';

enum LocationStatus { ready, denied, deniedForever, serviceOff, unknown }

/// Thin wrapper around the static geolocator API so the rules below can be
/// tested deterministically with a fake stream of positions.
abstract class GeolocatorFacade {
  Future<bool> isLocationServiceEnabled();

  Future<LocationPermission> checkPermission();

  Future<LocationPermission> requestPermission();

  Stream<Position> positionStream(LocationSettings settings);

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

class DeviceGeolocatorFacade implements GeolocatorFacade {
  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Stream<Position> positionStream(LocationSettings settings) =>
      Geolocator.getPositionStream(locationSettings: settings);

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

/// Listens for positions while the camera screen is open and keeps the best
/// fix seen in the last ten seconds.
class LocationService {
  LocationService({
    GeolocatorFacade? facade,
    DateTime Function()? now,
  })  : _facade = facade ?? DeviceGeolocatorFacade(),
        _now = now ?? DateTime.now;

  static const double goodEnoughM = 30.0;
  static const double greenM = 15.0;
  /// The API rejects weaker fixes, so the shutter must never send them.
  static const double maxAcceptedAccuracyM = 100.0;
  static const Duration maxFixAge = Duration(seconds: 20);
  static const Duration bestFixWindow = Duration(seconds: 10);
  static const Duration weakOverrideAfter = Duration(seconds: 45);

  final GeolocatorFacade _facade;
  final DateTime Function() _now;

  StreamSubscription<Position>? _sub;
  Position? _best;
  final StreamController<CapturedFix?> _controller =
      StreamController<CapturedFix?>.broadcast();

  Stream<CapturedFix?> get fixes => _controller.stream;

  CapturedFix? get current => _best == null ? null : _toFix(_best!);

  bool get isGoodEnough => (_best?.accuracy ?? double.infinity) <= goodEnoughM;

  bool get isGreen => (_best?.accuracy ?? double.infinity) <= greenM;

  Position? get debugBest => _best;

  /// Reads the saved permission only. Safe to call every time the camera opens.
  Future<LocationStatus> checkStatus() async {
    if (!await _facade.isLocationServiceEnabled()) {
      return LocationStatus.serviceOff;
    }
    return _statusFromPermission(await _facade.checkPermission());
  }

  /// Shows the system dialog. Only the first-launch screen or the help card
  /// may call this, never the camera boot path.
  Future<LocationStatus> requestPermission() async {
    await _facade.requestPermission();
    return checkStatus();
  }

  /// Backwards-compatible helper for callers that intentionally prompt.
  Future<LocationStatus> ensurePermission() async {
    var status = await checkStatus();
    if (status == LocationStatus.denied) {
      status = await requestPermission();
    }
    return status;
  }

  LocationStatus _statusFromPermission(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationStatus.ready;
      case LocationPermission.deniedForever:
        return LocationStatus.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationStatus.denied;
    }
  }

  void start() {
    _sub?.cancel();
    _best = null;
    const settings = LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
    );
    _sub = _facade.positionStream(settings).listen(
          (position) => _accept(position),
          onError: (Object _, StackTrace _) {
            // The stream stays alive; the UI keeps showing "Locating".
          },
        );
  }

  void _accept(Position position) {
    final best = _best;
    final bestIsOld =
        best == null || _now().difference(best.timestamp) > bestFixWindow;
    if (best == null || bestIsOld || position.accuracy <= best.accuracy) {
      _best = position;
      if (!_controller.isClosed) _controller.add(_toFix(position));
    }
  }

  /// Call at the moment the shutter is pressed. A fix older than 20 seconds
  /// is rejected so a stale position from another place is never stored.
  CapturedFix? snapshotForShutter() {
    final position = _best;
    if (position == null) return null;
    if (_now().difference(position.timestamp) > maxFixAge) return null;
    return _toFix(position);
  }

  Future<bool> openSettings(LocationStatus status) => status == LocationStatus.serviceOff
      ? _facade.openLocationSettings()
      : _facade.openAppSettings();

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  void dispose() {
    stop();
    _controller.close();
  }

  CapturedFix _toFix(Position position) => CapturedFix(
        lat: position.latitude,
        lng: position.longitude,
        accuracyM: position.accuracy,
        capturedAt: position.timestamp,
        isMocked: position.isMocked,
        altitudeM: position.altitude,
        headingDeg: position.heading,
      );
}
