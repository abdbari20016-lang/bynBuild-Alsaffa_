import 'package:geolocator/geolocator.dart';

import '../core/app_state.dart';

/// Returns null on success, otherwise a string key describing the problem.
/// One-shot fix only: no background tracking, to save battery.
Future<String?> detectLocation(AppState state) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return 'locOff';
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied) return 'locDenied';
    if (p == LocationPermission.deniedForever) return 'locForever';
    Position? pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)),
      );
    } catch (_) {
      pos = await Geolocator.getLastKnownPosition();
    }
    if (pos == null) return 'locFail';
    await state.setLocation(pos.latitude, pos.longitude);
    return null;
  } catch (_) {
    return 'locFail';
  }
}
