import 'package:hijri/hijri_calendar.dart';

const hijriMonths = [
  ['محرم', 'Muharram'], ['صفر', 'Safar'], ['ربيع الأول', "Rabi' I"], ['ربيع الآخر', "Rabi' II"],
  ['جمادى الأولى', 'Jumada I'], ['جمادى الآخرة', 'Jumada II'], ['رجب', 'Rajab'], ['شعبان', "Sha'ban"],
  ['رمضان', 'Ramadan'], ['شوال', 'Shawwal'], ['ذو القعدة', "Dhu al-Qi'dah"], ['ذو الحجة', 'Dhu al-Hijjah'],
];

const gregorianMonths = [
  ['جانفي / يناير', 'January'], ['فيفري / فبراير', 'February'], ['مارس', 'March'], ['أفريل / أبريل', 'April'],
  ['ماي / مايو', 'May'], ['جوان / يونيو', 'June'], ['جويلية / يوليو', 'July'], ['أوت / أغسطس', 'August'],
  ['سبتمبر', 'September'], ['أكتوبر', 'October'], ['نوفمبر', 'November'], ['ديسمبر', 'December'],
];

const events = <(int, int, String, String)>[
  (1, 1, 'رأس السنة الهجرية', 'Hijri New Year'),
  (1, 10, 'يوم عاشوراء', 'Ashura'),
  (3, 12, 'ذكرى المولد النبوي', 'Mawlid'),
  (7, 27, 'ذكرى الإسراء والمعراج', "Isra and Mi'raj"),
  (8, 15, 'النصف من شعبان', "Mid-Sha'ban"),
  (9, 1, 'أول رمضان', 'Start of Ramadan'),
  (9, 27, 'ليلة القدر (تُرجى)', 'Laylat al-Qadr (expected)'),
  (10, 1, 'عيد الفطر', 'Eid al-Fitr'),
  (12, 9, 'يوم عرفة', 'Day of Arafah'),
  (12, 10, 'عيد الأضحى', 'Eid al-Adha'),
  (12, 11, 'أيام التشريق', 'Days of Tashriq'),
];

/// [offset] shifts the Umm al-Qura date to match the local moon sighting.
HijriCalendar hijriOf(DateTime date, int offset) =>
    HijriCalendar.fromDate(DateTime(date.year, date.month, date.day + offset, 12));

String hijriText(DateTime date, int offset, String lang) {
  final h = hijriOf(date, offset);
  return '${h.hDay} ${hijriMonths[h.hMonth - 1][lang == 'ar' ? 0 : 1]} ${h.hYear}${lang == 'ar' ? ' هـ' : ' AH'}';
}

String gregorianText(DateTime d, String lang) =>
    '${d.day} ${gregorianMonths[d.month - 1][lang == 'ar' ? 0 : 1]} ${d.year}';
