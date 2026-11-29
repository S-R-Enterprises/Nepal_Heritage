import 'package:shared_preferences/shared_preferences.dart';

import '../data/location_service.dart';

/// Remembers that the one-time location explanation was shown. The flag only
/// controls the explanation; the camera always re-checks the live permission.
class LocationOnboarding {
  LocationOnboarding(this._prefs);

  static const key = 'location_prompted';

  final SharedPreferences _prefs;

  bool get alreadyAsked => _prefs.getBool(key) ?? false;

  /// Call only from the first-launch screen's Allow button.
  Future<void> skip() => _prefs.setBool(key, true);

  Future<LocationStatus> askOnce(LocationService location) async {
    final status = await location.checkStatus();
    final wasAsked = alreadyAsked;
    await _prefs.setBool(key, true);
    if (status == LocationStatus.ready || wasAsked) {
      return status;
    }
    return location.requestPermission();
  }
}
