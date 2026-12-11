import 'package:geolocator/geolocator.dart';
import 'package:ems/core/utils/geo_utils.dart';

/// Reads the device's current GPS position or throws a user-friendly message.
Future<GeoFix> currentLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw 'Location is turned off on this device. Please enable GPS and try again.';
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw 'Location permission was denied. Allow location access in settings and try again.';
  }
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 15),
    ),
  );
  return GeoFix(position.latitude, position.longitude);
}
