import 'package:geolocator/geolocator.dart';

import '../utils/geo_utils.dart';

/// Ask the browser for the current position. Throws a readable message when it cannot.
/// On the web this only works on https:// pages (and on localhost).
Future<GeoFix> currentLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw 'Location is turned off on this device.';
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    throw 'Location permission was denied. Allow it in the browser settings and try again.';
  }
  final p = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
  );
  return GeoFix(p.latitude, p.longitude);
}
