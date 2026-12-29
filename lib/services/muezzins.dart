import 'dart:io';

import '../core/app_state.dart';
import 'native.dart';

class Muezzin {
  const Muezzin(this.id, this.ar, this.en, this.url);
  final String id, ar, en, url;
}

const _al = 'https://cdn.aladhan.com/audio/adhans';
const _gh = 'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main';

/// Audio is downloaded on demand and then played offline.
const muezzins = <Muezzin>[
  Muezzin('afasy1', 'مشاري راشد العفاسي', 'Mishary Alafasy', '$_al/a9.mp3'),
  Muezzin('afasy2', 'مشاري العفاسي (تلفزيون دبي)', 'Alafasy (Dubai TV)', '$_al/a4.mp3'),
  Muezzin('afasy3', 'مشاري العفاسي 3', 'Alafasy 3', '$_al/a7.mp3'),
  Muezzin('nafees', 'أحمد النفيس', 'Ahmad al-Nafees', '$_al/a1.mp3'),
  Muezzin('ozcan', 'مصطفى أوزجان (تركيا)', 'Mustafa Ozcan', '$_al/a2.mp3'),
  Muezzin('zahrani', 'منصور الزهراني', 'Mansour al-Zahrani', '$_al/a11-mansour-al-zahrani.mp3'),
  Muezzin('fajr_dz', 'أذان الفجر - الجزائر', 'Fajr - Algeria', '$_gh/Adhan_Fajr_Algeria_(أذان_الفجر_الجزائر).mp3'),
  Muezzin('fajr_makkah', 'أذان الفجر - الحرم المكي', 'Fajr - Makkah', '$_gh/Adhan_Fajr_Al_Haram_Al_Maki_(أذان_الفجر_الحرم_المكي).mp3'),
  Muezzin('fajr_madinah', 'أذان الفجر - الحرم المدني', 'Fajr - Madinah', '$_gh/Adhan_Fajr_Al_Haram_Al_Madani_(أذان_الفجر_الحرم_المدني).mp3'),
];

Future<void> downloadMuezzin(AppState state, Muezzin m) async {
  final dir = Directory('${await Native.filesDir()}/adhan');
  await dir.create(recursive: true);
  final file = File('${dir.path}/${m.id}.mp3');
  final tmp = File('${file.path}.part');
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final res = await (await client.getUrl(Uri.parse(Uri.encodeFull(m.url)))).close();
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    await res.pipe(tmp.openWrite()).timeout(const Duration(minutes: 3));
    if (await tmp.length() < 10000) throw const HttpException('file too small');
    await tmp.rename(file.path);
    await state.setValue('path_${m.id}', file.path, schedule: true);
  } finally {
    client.close(force: true);
    if (await tmp.exists()) await tmp.delete();
  }
}

/// iOS may move the app container after an update; drop stale paths.
bool isDownloaded(AppState s, String id) {
  final p = s.prefs.getString('path_$id');
  return p != null && File(p).existsSync();
}
