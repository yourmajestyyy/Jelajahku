import 'package:flutter/material.dart';

const kOrange = Color(0xFFFC4C02);
const kOrangeDark = Color(0xFFD93A00);
const kInk = Color(0xFF242428);
const kBg = Color(0xFFF4F4F6);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kOrange,
    primary: kOrange,
    brightness: Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: kInk,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    ),
  );
}
