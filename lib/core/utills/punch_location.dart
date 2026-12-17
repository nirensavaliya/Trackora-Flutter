import 'package:geolocator/geolocator.dart';

class PunchLocation {
  final double lat;
  final double lng;

  const PunchLocation({required this.lat, required this.lng});
}

Future<void> requestLocationPermission() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    await Geolocator.requestPermission();
  }
}

Future<PunchLocation> readPunchLocation() async {
  final serviceOn = await Geolocator.isLocationServiceEnabled();
  if (!serviceOn) {
    throw Exception('Turn on location to punch');
  }

  final permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw Exception('Location permission is required to punch');
  }

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 15),
    ),
  );

  return PunchLocation(lat: position.latitude, lng: position.longitude);
}