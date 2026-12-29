import 'package:flutter/services.dart';

/// Bridge to the Kotlin / Swift code (alarms, adhan playback, compass).
class Native {
  static const _c = MethodChannel('alsafa/native');
  static const _compass = EventChannel('alsafa/compass');

  static Future<void> schedule(List<Map<String, Object?>> alarms, {required bool respectSilent, required String stopLabel}) =>
      _c.invokeMethod('schedule', {'alarms': alarms, 'respectSilent': respectSilent, 'stopLabel': stopLabel});

  static Future<void> testAlarm(Map<String, Object?> alarm, {required String stopLabel}) =>
      _c.invokeMethod('test', {'alarm': alarm, 'stopLabel': stopLabel});

  static Future<bool> requestNotifications() async => await _c.invokeMethod<bool>('requestNotifications') ?? false;

  /// Keys: notifications, exact, battery (all bool).
  static Future<Map<String, bool>> status() async =>
      (await _c.invokeMapMethod<String, bool>('status')) ?? const {};

  static Future<void> openSettings(String which) => _c.invokeMethod('openSettings', which);
  static Future<String> filesDir() async => (await _c.invokeMethod<String>('filesDir'))!;
  static Future<String?> pickAudio() => _c.invokeMethod<String>('pickAudio');
  static Future<void> stopAdhan() => _c.invokeMethod('stopAdhan');

  static Future<void> setPersistentNotification({required bool enabled, String title = '', String city = '', String hijri = '', int? nextAt, String lang = 'ar'}) =>
      _c.invokeMethod('persistentNotification', {'enabled': enabled, 'title': title, 'city': city, 'hijri': hijri, 'nextAt': nextAt, 'lang': lang});

  /// Events: {heading: degrees from true north, accurate: bool}.
  static Stream<Map<Object?, Object?>> compass(double lat, double lng) =>
      _compass.receiveBroadcastStream({'lat': lat, 'lng': lng}).map((e) => e as Map<Object?, Object?>);
}
