import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/native.dart';
import '../services/scheduler.dart';
import '../services/prayer_service.dart';
import '../services/hijri_service.dart';

const prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

class City {
  const City(this.country, this.ar, this.en, this.lat, this.lng);
  final String country, ar, en;
  final double lat, lng;
  static City fromJson(Map<String, dynamic> j) => City(
      j['c'] as String, j['ar'] as String, j['en'] as String,
      (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());
}

/// Single source of truth: settings are persisted on every change.
class AppState extends ChangeNotifier {
  AppState._(this.prefs, this.cities);
  final SharedPreferences prefs;
  final List<City> cities;
  Timer? _debounce;
  String? scheduleError;

  static Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    var cities = <City>[];
    try {
      final raw = jsonDecode(await rootBundle.loadString('assets/data/cities.json')) as List;
      cities = raw.map((e) => City.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('cities: $e');
    }
    final s = AppState._(prefs, cities);
    s.reschedule();
    return s;
  }

  String get lang => prefs.getString('lang') ?? 'ar';
  ThemeMode get themeMode => ThemeMode.values[prefs.getInt('theme') ?? 0];
  double? get lat => prefs.getDouble('lat');
  double? get lng => prefs.getDouble('lng');
  bool get hasLocation => lat != null && lng != null;
  String get method => prefs.getString('method') ?? 'auto';
  bool get hanafi => prefs.getBool('hanafi') ?? false;
  int adjust(String p) => prefs.getInt('adj_$p') ?? 0;
  bool notify(String p) => prefs.getBool('notify_$p') ?? true;
  bool sound(String p) => prefs.getBool('sound_$p') ?? true;
  bool get respectSilent => prefs.getBool('respectSilent') ?? true;
  bool get persistentNotification => prefs.getBool('persistentNotification') ?? false;
  String get voice => prefs.getString('voice') ?? 'none';
  String get fajrVoice => prefs.getString('fajrVoice') ?? 'none';
  String? voicePath(bool fajr) => prefs.getString('path_${fajr ? fajrVoice : voice}');
  String get reciter => prefs.getString('reciter') ?? 'Alafasy_128kbps';
  double get fontSize => prefs.getDouble('fontSize') ?? 28;
  int get hijriOffset => prefs.getInt('hijriOffset') ?? 0;

  City? get nearestCity {
    if (!hasLocation) return null;
    City? best;
    var bestD = double.infinity;
    for (final c in cities) {
      final dLat = c.lat - lat!, dLng = c.lng - lng!;
      final d = dLat * dLat + dLng * dLng;
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    }
    return bestD < 4 ? best : null; // about 2 degrees
  }

  String get placeName {
    if (!hasLocation) return '';
    final name = prefs.getString('cityName_$lang');
    if (name != null) return name;
    final c = nearestCity;
    if (c != null) return '${trNear()} ${lang == 'ar' ? c.ar : c.en}';
    return '${lat!.toStringAsFixed(2)}, ${lng!.toStringAsFixed(2)}';
  }

  String trNear() => lang == 'ar' ? 'قرب' : 'Near';

  Future<void> setValue(String key, Object? value, {bool schedule = false}) async {
    if (value == null) {
      await prefs.remove(key);
    } else if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    } else if (value is double) {
      await prefs.setDouble(key, value);
    } else if (value is String) {
      await prefs.setString(key, value);
    }
    notifyListeners();
    if (schedule) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 600), reschedule);
    }
  }

  Future<void> setLocation(double lat, double lng, {City? city}) async {
    await prefs.setDouble('lat', lat);
    await prefs.setDouble('lng', lng);
    if (city == null) {
      await prefs.remove('cityName_ar');
      await prefs.remove('cityName_en');
    } else {
      await prefs.setString('cityName_ar', city.ar);
      await prefs.setString('cityName_en', city.en);
    }
    notifyListeners();
    await reschedule();
  }

  Future<void> reschedule() async {
    try {
      await Native.schedule(buildAlarms(this), respectSilent: respectSilent, stopLabel: lang == 'ar' ? 'إيقاف الأذان' : 'Stop adhan');
      if (persistentNotification && hasLocation) {
        final now = DateTime.now();
        final next = nextPrayer(this, now);
        final hijri = hijriText(now, hijriOffset, lang);
        await Native.setPersistentNotification(
          enabled: true,
          title: '${trLang(lang, 'next')}: ${trLang(lang, next.key)}',
          city: placeName,
          hijri: hijri,
          nextAt: next.value.millisecondsSinceEpoch,
          lang: lang,
        );
      } else {
        await Native.setPersistentNotification(enabled: false);
      }
      scheduleError = null;
    } on MissingPluginException {
      // Unit tests / unsupported platforms.
    } catch (e) {
      debugPrint('schedule: $e');
      scheduleError = '$e';
      notifyListeners();
    }
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
