import 'dart:io';

import '../core/app_state.dart';
import '../core/strings.dart';
import 'prayer_service.dart';

/// iOS keeps at most 64 pending notifications; Android allows 500 alarms.
List<Map<String, Object?>> buildAlarms(AppState s) {
  if (!s.hasLocation) return [];
  final limit = Platform.isIOS ? 60 : 150;
  final now = DateTime.now();
  final out = <Map<String, Object?>>[];
  for (var d = 0; d < 31 && out.length < limit; d++) {
    final times = prayerTimes(s, DateTime(now.year, now.month, now.day + d));
    for (final p in prayerKeys) {
      final at = times[p]!;
      final notify = s.notify(p), sound = s.sound(p);
      if (!at.isAfter(now) || (!notify && !sound) || out.length >= limit) continue;
      out.add({
        'id': out.length,
        'time': at.millisecondsSinceEpoch,
        'title': '${trLang(s.lang, 'timeFor')} ${trLang(s.lang, p)}',
        'body': s.placeName,
        'notify': notify,
        'sound': sound,
        'path': sound ? s.voicePath(p == 'fajr') : null,
      });
    }
  }
  return out;
}
