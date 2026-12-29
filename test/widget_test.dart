import 'dart:convert';
import 'dart:io';

import 'package:al_safa/services/prayer_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Quran data is complete', () {
    final q = jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List;
    expect(q.length, 114);
    expect(q.fold<int>(0, (n, s) => n + ((s as Map)['ayahs'] as List).length), 6236);
  });

  test('Qibla from Algiers points east-southeast', () {
    expect(qiblaBearing(36.7538, 3.0588), inInclusiveRange(95, 115));
  });
}
