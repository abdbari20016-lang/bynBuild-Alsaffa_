import 'dart:convert';

import 'package:flutter/services.dart';

class Surah {
  Surah(this.number, this.name, this.en, this.meccan, this.ayahs);
  final int number;
  final String name, en;
  final bool meccan;
  final List<String> ayahs;
}

List<Surah>? _cache;

Future<List<Surah>> loadQuran() async {
  if (_cache != null) return _cache!;
  final raw = jsonDecode(await rootBundle.loadString('assets/data/quran.json')) as List;
  return _cache = [
    for (final s in raw.cast<Map<String, dynamic>>())
      Surah(s['n'] as int, s['name'] as String, s['en'] as String, s['meccan'] as bool,
          (s['ayahs'] as List).cast<String>())
  ];
}

const reciters = <String, List<String>>{
  'Alafasy_128kbps': ['مشاري العفاسي', 'Alafasy'],
  'Husary_128kbps': ['محمود خليل الحصري', 'Al-Husary'],
  'Minshawy_Murattal_128kbps': ['محمد صديق المنشاوي', 'Al-Minshawi'],
  'Abdul_Basit_Murattal_192kbps': ['عبد الباسط عبد الصمد', 'Abdul Basit'],
  'Abdurrahmaan_As-Sudais_192kbps': ['عبد الرحمن السديس', 'As-Sudais'],
  'Saood_ash-Shuraym_128kbps': ['سعود الشريم', 'Ash-Shuraim'],
  'MaherAlMuaiqly128kbps': ['ماهر المعيقلي', 'Al-Muaiqly'],
};

String ayahAudioUrl(String reciter, int surah, int ayah) =>
    'https://everyayah.com/data/$reciter/${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';
