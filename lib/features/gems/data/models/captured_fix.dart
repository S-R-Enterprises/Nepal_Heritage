/// A single, trustworthy GPS fix taken at the moment of capture.
///
/// Coordinates stored here are always the *original* fix. If the user moves
/// the pin later, the adjusted coordinates are stored separately on the queue
/// row so an editor can see both.
class CapturedFix {
  const CapturedFix({
    required this.lat,
    required this.lng,
    required this.accuracyM,
    required this.capturedAt,
    required this.isMocked,
    this.altitudeM,
    this.headingDeg,
  });

  final double lat;
  final double lng;
  final double accuracyM;
  final DateTime capturedAt;
  final bool isMocked;
  final double? altitudeM;
  final double? headingDeg;

  CapturedFix copyWith({
    double? lat,
    double? lng,
    double? accuracyM,
    DateTime? capturedAt,
    bool? isMocked,
    double? altitudeM,
    double? headingDeg,
  }) {
    return CapturedFix(
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      accuracyM: accuracyM ?? this.accuracyM,
      capturedAt: capturedAt ?? this.capturedAt,
      isMocked: isMocked ?? this.isMocked,
      altitudeM: altitudeM ?? this.altitudeM,
      headingDeg: headingDeg ?? this.headingDeg,
    );
  }

  @override
  String toString() =>
      'CapturedFix(lat: $lat, lng: $lng, accuracyM: $accuracyM, '
      'capturedAt: $capturedAt, isMocked: $isMocked)';
}
