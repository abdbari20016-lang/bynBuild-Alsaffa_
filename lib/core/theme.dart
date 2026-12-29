import 'package:flutter/material.dart';

const kBlue = Color(0xFFB8875A); // legacy name retained for existing widgets
const kBlueDark = Color(0xFF8A5A35);
const kBlueLight = Color(0xFFF2E7DC);
const kBrown = Color(0xFFB8875A);
const kBrownDark = Color(0xFF8A5A35);

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: kBrown, brightness: b).copyWith(
    primary: dark ? const Color(0xFFD6AE87) : kBrownDark,
    secondary: dark ? const Color(0xFFB8875A) : kBrown,
    surface: dark ? const Color(0xFF211A15) : const Color(0xFFFFFEFC),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF17120F) : const Color(0xFFFAF8F5),
    appBarTheme: AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: dark ? const Color(0xFF17120F) : const Color(0xFFFAF8F5),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF211A15) : Colors.white,
      indicatorColor: dark ? const Color(0xFF493322) : const Color(0xFFF2E7DC),
    ),
    cardTheme: CardThemeData(color: dark ? const Color(0xFF211A15) : Colors.white, elevation: 0),
  );
}
