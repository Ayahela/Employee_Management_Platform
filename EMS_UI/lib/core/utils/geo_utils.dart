import 'dart:math' as math;

/// A GPS coordinate fix.
class GeoFix {
  const GeoFix(this.lat, this.lng);

  final double lat;
  final double lng;
}

/// Distance in metres between two coordinates (Haversine formula).
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const earthRadiusM = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * earthRadiusM * math.asin(math.min(1, math.sqrt(a)));
}
