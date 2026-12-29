import 'dart:math';

import 'package:adhan/adhan.dart';

import '../core/app_state.dart';

const methodNames = <String, List<String>>{
  'algeria': ['وزارة الشؤون الدينية - الجزائر (18°/17°)', 'Algeria (18°/17°)'],
  'mwl': ['رابطة العالم الإسلامي', 'Muslim World League'],
  'egypt': ['الهيئة المصرية العامة للمساحة', 'Egyptian'],
  'makkah': ['أم القرى - مكة المكرمة', 'Umm al-Qura'],
  'karachi': ['جامعة العلوم الإسلامية - كراتشي', 'Karachi'],
  'dubai': ['دبي', 'Dubai'],
  'kuwait': ['الكويت', 'Kuwait'],
  'qatar': ['قطر', 'Qatar'],
  'turkey': ['رئاسة الشؤون الدينية - تركيا', 'Turkey'],
  'isna': ['أمريكا الشمالية (ISNA)', 'North America (ISNA)'],
  'singapore': ['سنغافورة وجنوب شرق آسيا', 'Singapore'],
};

const _byCountry = {
  'DZ': 'algeria', 'EG': 'egypt', 'SD': 'egypt', 'LY': 'egypt', 'SA': 'makkah', 'YE': 'makkah',
  'PK': 'karachi', 'AE': 'dubai', 'KW': 'kuwait', 'QA': 'qatar', 'TR': 'turkey',
  'US': 'isna', 'CA': 'isna', 'MY': 'singapore', 'ID': 'singapore',
};

String effectiveMethod(AppState s) =>
    s.method != 'auto' ? s.method : _byCountry[s.nearestCity?.country] ?? 'mwl';

CalculationParameters _params(String key) {
  switch (key) {
    case 'algeria':
      final p = CalculationMethod.other.getParameters();
      p.fajrAngle = 18.0;
      p.ishaAngle = 17.0;
      return p;
    case 'egypt':
      return CalculationMethod.egyptian.getParameters();
    case 'makkah':
      return CalculationMethod.umm_al_qura.getParameters();
    case 'karachi':
      return CalculationMethod.karachi.getParameters();
    case 'dubai':
      return CalculationMethod.dubai.getParameters();
    case 'kuwait':
      return CalculationMethod.kuwait.getParameters();
    case 'qatar':
      return CalculationMethod.qatar.getParameters();
    case 'turkey':
      return CalculationMethod.turkey.getParameters();
    case 'isna':
      return CalculationMethod.north_america.getParameters();
    case 'singapore':
      return CalculationMethod.singapore.getParameters();
    default:
      return CalculationMethod.muslim_world_league.getParameters();
  }
}

/// Times for one calendar day, in the phone's time zone. Includes sunrise.
Map<String, DateTime> prayerTimes(AppState s, DateTime day) {
  final params = _params(effectiveMethod(s));
  params.madhab = s.hanafi ? Madhab.hanafi : Madhab.shafi;
  final t = PrayerTimes(Coordinates(s.lat!, s.lng!), DateComponents.from(day), params);
  DateTime adj(DateTime d, String k) => d.toLocal().add(Duration(minutes: s.adjust(k)));
  return {
    'fajr': adj(t.fajr, 'fajr'),
    'sunrise': t.sunrise.toLocal(),
    'dhuhr': adj(t.dhuhr, 'dhuhr'),
    'asr': adj(t.asr, 'asr'),
    'maghrib': adj(t.maghrib, 'maghrib'),
    'isha': adj(t.isha, 'isha'),
  };
}

MapEntry<String, DateTime> nextPrayer(AppState s, DateTime now) {
  for (var d = 0; d < 2; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    for (final e in prayerTimes(s, day).entries) {
      if (e.key != 'sunrise' && e.value.isAfter(now)) return e;
    }
  }
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  return MapEntry('fajr', prayerTimes(s, tomorrow)['fajr']!);
}

/// Great-circle initial bearing to the Kaaba, degrees clockwise from true north.
double qiblaBearing(double lat, double lng) {
  const kLat = 21.422487 * pi / 180, kLng = 39.826206 * pi / 180;
  final p = lat * pi / 180, d = kLng - lng * pi / 180;
  final b = atan2(sin(d), cos(p) * tan(kLat) - sin(p) * cos(d));
  return (b * 180 / pi + 360) % 360;
}
