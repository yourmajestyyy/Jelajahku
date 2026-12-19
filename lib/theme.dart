import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'tr.dart' show tr;

/// true = mode gelap, false = mode terang (gaya Strava).
final ValueNotifier<bool> isDark = ValueNotifier(true);
bool get _d => isDark.value;

Color get cBg => _d ? const Color(0xFF0A1226) : const Color(0xFFFFFFFF);
Color get cCard => _d ? const Color(0xFF111B33) : const Color(0xFFF4F4F4);
Color get cBorder => _d ? const Color(0xFF1E2B4D) : const Color(0xFFE3E2E6);
Color get cMuted => _d ? const Color(0xFF94A3B8) : const Color(0xFF46474A);
Color get cText => _d ? Colors.white : const Color(0xFF121212);
Color get cTeal => _d ? const Color(0xFF1BA6A0) : const Color(0xFFFC4C02);
Color get cTealLight => _d ? const Color(0xFF61D9D2) : const Color(0xFFFF7A3D);

// Token tambahan dari Figma (mode terang). Mode gelap tetap memakai warna lama.
Color get cBtn => _d ? const Color(0xFF1BA6A0) : const Color(0xFFD94000); // tombol utama
Color get cOnBtn => _d ? Colors.white : const Color(0xFF060606); // teks di tombol utama
Color get cLink => _d ? const Color(0xFF61D9D2) : const Color(0xFF852400); // tautan teks
const cBrandOrange = Color(0xFFFC4C02); // oranye logo, dot aktif, progress
const cOverlay = Color(0xD9121212); // kartu overlay di atas foto
const cXpChipBg = Color(0xFF5E1700);
const cXpChipText = Color(0xFFFFDBD0);

/// Teks isi: Instrument Sans.
TextStyle bodyFont({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? lineHeight, // dalam px, seperti di Figma
  double letterSpacing = 0,
}) =>
    GoogleFonts.instrumentSans(
      fontSize: size,
      fontWeight: weight,
      color: color ?? cText,
      height: lineHeight == null ? null : lineHeight / size,
      letterSpacing: letterSpacing,
    );

/// Judul: Mulish.
TextStyle headFont({
  double size = 24,
  FontWeight weight = FontWeight.w800,
  Color? color,
  double? lineHeight,
  double letterSpacing = 0,
}) =>
    GoogleFonts.mulish(
      fontSize: size,
      fontWeight: weight,
      color: color ?? cText,
      height: lineHeight == null ? null : lineHeight / size,
      letterSpacing: letterSpacing,
    );
const cGreen = Color(0xFF7BC043);
const cOrange = Color(0xFFF28C28);
const cPurple = Color(0xFF6C4FD0);
const cDanger = Color(0xFFFF6B6B);

const tierNames = ['Perunggu', 'Perak', 'Emas', 'Platinum', 'Berlian'];
const tierColors = [
  Color(0xFFCD7F32),
  Color(0xFFE2E8F0),
  Color(0xFFF59E0B),
  Color(0xFF38BDF8),
  Color(0xFFC084FC),
];
const tierXp = [50, 100, 150, 250, 500];

ThemeData buildTheme() {
  final base = ThemeData(
    brightness: _d ? Brightness.dark : Brightness.light,
    useMaterial3: true,
    scaffoldBackgroundColor: cBg,
    colorScheme: (_d ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: cTeal,
      onPrimary: Colors.white,
      secondary: cGreen,
      surface: cCard,
      error: cDanger,
    ),
  );
  return base.copyWith(
    textTheme: GoogleFonts.instrumentSansTextTheme(base.textTheme).apply(bodyColor: cText, displayColor: cText),
    appBarTheme: AppBarTheme(
      backgroundColor: cBg,
      foregroundColor: cText,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(color: cText, fontSize: 17, fontWeight: FontWeight.w700),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: cCard,
      contentTextStyle: TextStyle(color: cText),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cBorder),
      ),
    ),
    dividerColor: cBorder,
  );
}

InputDecoration inset(String hint, {IconData? icon, Widget? suffix}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: tr(hint),
    hintStyle: TextStyle(color: cMuted),
    prefixIcon: icon == null ? null : Icon(icon, color: cMuted),
    suffixIcon: suffix,
    filled: true,
    fillColor: _d ? cBg : cCard,
    contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
    border: b(cBorder),
    enabledBorder: b(cBorder),
    focusedBorder: b(cTeal, 1.5),
  );
}

ButtonStyle tealStyle({double h = 52}) => FilledButton.styleFrom(
      backgroundColor: cBtn,
      foregroundColor: cOnBtn,
      disabledBackgroundColor: cBtn.withAlpha(70),
      disabledForegroundColor: Colors.white54,
      minimumSize: Size.fromHeight(h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );

ButtonStyle ghostStyle({Color? color, double h = 52}) => OutlinedButton.styleFrom(
      foregroundColor: color ?? cText,
      backgroundColor: cCard,
      side: BorderSide(color: color == null ? cBorder : color.withAlpha(150)),
      minimumSize: Size.fromHeight(h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    );
