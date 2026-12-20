import 'dart:typed_data';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart' show fmtDate, fmtTime;

// Warna khusus layar kamera / watermark (gelap di Figma) dan status GPS.
const kDarkBg = Color(0xFF121212);
const kDarkSurface = Color(0xFF202124);
const kDarkLine = Color(0xFF2F3033);
const kGpsOkBg = Color(0xFFC5FFC8);
const kGpsOkText = Color(0xFF003914);
const kGpsOkChip = Color(0xFF006E2D);
const kGpsDarkBg = Color(0xFF003914);
const kGpsDarkText = Color(0xFF7FFC97);
const kWarnBg = Color(0xFF5E1700);
const kWarnText = Color(0xFFFFDBD0);
const kSoftGrey = Color(0xFFC7C6CA);

/// Gaya teks angka/koordinat (Source Code Pro, seperti di Figma).
TextStyle monoFont({Color? color, double size = 12}) => GoogleFonts.sourceCodePro(
      fontSize: size,
      fontWeight: FontWeight.w500,
      color: color ?? cText,
      height: 15 / 12,
    );

String degText(double v) => '${v.toStringAsFixed(4)}°';
String latLngText(double lat, double lng) => '${degText(lat)}, ${degText(lng)}';

/// WIB / WITA / WIT, atau UTC±n di luar Indonesia.
String tzLabel(DateTime d) {
  final off = d.timeZoneOffset;
  if (off.inMinutes % 60 == 0) {
    switch (off.inHours) {
      case 7:
        return 'WIB';
      case 8:
        return 'WITA';
      case 9:
        return 'WIT';
    }
  }
  final h = off.inHours;
  return 'UTC${h >= 0 ? '+' : ''}$h';
}

String stampDate(DateTime d) => '${fmtDate(d)} • ${fmtTime(d)} ${tzLabel(d)}';

Widget _circleBtn({required IconData icon, required VoidCallback? onTap, required Color bg, Color fg = Colors.white}) =>
    Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20, color: fg)),
      ),
    );

Widget _pill(String text, {required Color bg, required Color fg, IconData? icon, bool raw = false}) {
  final style = bodyFont(size: 12, weight: FontWeight.w600, color: fg, lineHeight: 14, letterSpacing: 0.3);
  return Container(
    padding: EdgeInsets.symmetric(horizontal: icon == null ? 8 : 12, vertical: icon == null ? 4 : 4),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 4)],
      raw ? m.Text(text, style: style) : Text(text, style: style),
    ]),
  );
}

// ============================================================ 1. Kamera & GPS
/// Layar sebelum memotret: status GPS langsung + tombol rana.
/// Catatan: foto diambil lewat kamera sistem (image_picker), jadi latar di sini polos,
/// bukan pratinjau kamera langsung.
class CameraGpsView extends StatelessWidget {
  final Position? live;
  final String? gpsMsg;
  final bool busy, mobile;
  final VoidCallback onClose, onShutter, onRefreshGps;

  const CameraGpsView({
    super.key,
    required this.live,
    required this.gpsMsg,
    required this.busy,
    required this.mobile,
    required this.onClose,
    required this.onShutter,
    required this.onRefreshGps,
  });

  Widget _gpsPill() {
    final p = live;
    if (p != null && p.accuracy <= 150) {
      return _pill('GPS Terkunci ±${p.accuracy.round()}m', bg: kGpsDarkBg, fg: kGpsDarkText, icon: Icons.gps_fixed, raw: true);
    }
    if (p != null) {
      return _pill('Sinyal lemah ±${p.accuracy.round()}m', bg: kWarnBg, fg: kWarnText, icon: Icons.gps_not_fixed, raw: true);
    }
    return _pill(gpsMsg ?? 'Mencari GPS...', bg: kWarnBg, fg: kWarnText, icon: Icons.gps_not_fixed);
  }

  @override
  Widget build(BuildContext context) {
    final p = live;
    return Scaffold(
      backgroundColor: kDarkBg,
      body: Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.2),
                radius: 1.0,
                colors: [Color(0xFF2A2B2F), kDarkBg],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _circleBtn(icon: Icons.close, onTap: onClose, bg: const Color(0xB3121212)),
                _gpsPill(),
                const SizedBox(width: 40, height: 40),
              ]),
            ),
            Expanded(
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 224,
                    height: 224,
                    padding: const EdgeInsets.all(10),
                    alignment: Alignment.bottomCenter,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xCCFC4C02), width: 2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xCC121212), borderRadius: BorderRadius.circular(6)),
                      child: m.Text(p == null ? '-.----°, -.----°' : latLngText(p.latitude, p.longitude),
                          style: monoFont(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xB3121212), borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      mobile ? 'Kamera wajib aktif untuk verifikasi kunjungan sah' : 'Mode uji: foto dipilih dari galeri',
                      style: bodyFont(size: 12, color: Colors.white, lineHeight: 16, letterSpacing: 0.1),
                    ),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.only(bottom: 4),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: cBrandOrange, width: 2))),
                  child: Text('Foto Bukti',
                      style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 16, letterSpacing: 0.2)),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Material(
                    color: kDarkSurface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: kDarkLine)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onRefreshGps,
                      child: const SizedBox(width: 48, height: 48, child: Icon(Icons.my_location, size: 22, color: Colors.white)),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: GestureDetector(
                        onTap: busy ? null : onShutter,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                          child: Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: cBrandOrange),
                            child: busy
                                ? const SizedBox(
                                    width: 26,
                                    height: 26,
                                    child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48, height: 48),
                ]),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ======================================================= 2. Watermark otomatis
class WatermarkView extends StatelessWidget {
  final Uint8List photo;
  final String name;
  final PlaceCategory? cat;
  final double lat, lng, accuracy;
  final DateTime at;
  final bool verified;
  final VoidCallback onRetake, onNext;

  const WatermarkView({
    super.key,
    required this.photo,
    required this.name,
    required this.cat,
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.at,
    required this.verified,
    required this.onRetake,
    required this.onNext,
  });

  Widget _cell(String t) => m.Text(t, style: monoFont(color: kSoftGrey));

  @override
  Widget build(BuildContext context) {
    final title = name.trim().isEmpty ? 'Tempat baru' : name.trim();
    return Scaffold(
      backgroundColor: kDarkBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _circleBtn(icon: Icons.arrow_back, onTap: onRetake, bg: kDarkSurface),
                Text('Watermark Otomatis',
                    style: headFont(size: 17, weight: FontWeight.w700, color: Colors.white, lineHeight: 22, letterSpacing: -0.1)),
                verified
                    ? _pill('GPS Valid', bg: kGpsDarkBg, fg: kGpsDarkText)
                    : _pill('Mode Uji', bg: kWarnBg, fg: kWarnText),
              ]),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(border: Border.all(color: kDarkLine), borderRadius: BorderRadius.circular(16)),
                        child: Stack(fit: StackFit.expand, children: [
                          Image.memory(photo, fit: BoxFit.cover),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [Color(0xF2121212), Color(0xBF121212), Color(0x00121212)],
                                  stops: [0, 0.5, 1],
                                ),
                              ),
                              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                  Expanded(
                                    child: m.Text(title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: headFont(size: 17, weight: FontWeight.w700, color: Colors.white, lineHeight: 22, letterSpacing: -0.1)),
                                  ),
                                  if (cat != null) ...[
                                    const SizedBox(width: 8),
                                    _pill(cat!.name, bg: kWarnBg, fg: kWarnText),
                                  ],
                                ]),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.only(top: 5),
                                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: kDarkLine))),
                                  child: Column(children: [
                                    Row(children: [
                                      Expanded(child: _cell('LAT ${degText(lat)}')),
                                      Expanded(child: _cell('AKURASI ±${accuracy.round()}m')),
                                    ]),
                                    const SizedBox(height: 4),
                                    Row(children: [
                                      Expanded(child: _cell('LON ${degText(lng)}')),
                                      Expanded(child: _cell('${fmtDate(at).toUpperCase()} ${fmtTime(at)}')),
                                    ]),
                                  ]),
                                ),
                                const SizedBox(height: 4),
                                Row(children: [
                                  const Icon(Icons.verified, size: 14, color: cBrandOrange),
                                  const SizedBox(width: 4),
                                  Text('Terverifikasi oleh Jelajahku',
                                      style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3)),
                                ]),
                              ]),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(children: [
              Expanded(
                child: Material(
                  color: kDarkSurface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: kDarkLine)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onRetake,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.refresh, size: 18, color: Colors.white),
                        const SizedBox(width: 4),
                        Text('Foto Ulang',
                            style: bodyFont(weight: FontWeight.w600, color: Colors.white, lineHeight: 18, letterSpacing: 0.1)),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Material(
                  color: const Color(0xFFD94000),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onNext,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('Lanjut Isi Detail',
                            style: bodyFont(weight: FontWeight.w600, color: const Color(0xFF060606), lineHeight: 18, letterSpacing: 0.1)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward, size: 18, color: Color(0xFF060606)),
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ================================================= 3. Pratinjau foto di form
/// Foto 4:3 dengan overlay watermark dan tombol "Foto Ulang" (layar Catat Kunjungan).
class PhotoStampPreview extends StatelessWidget {
  final Uint8List photo;
  final String name;
  final PlaceCategory? cat;
  final double lat, lng, accuracy;
  final DateTime at;
  final VoidCallback? onRetake;

  const PhotoStampPreview({
    super.key,
    required this.photo,
    required this.name,
    required this.cat,
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.at,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    final n = name.trim().isEmpty ? 'Tempat baru' : name.trim();
    final title = cat == null ? n : '$n • ${cat!.name}';
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(
          color: kDarkBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(fit: StackFit.expand, children: [
          Image.memory(photo, fit: BoxFit.cover),
          Positioned(
            top: 12,
            right: 12,
            child: Material(
              color: const Color(0xCC121212),
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onRetake,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.photo_camera_outlined, size: 16, color: Colors.white),
                    const SizedBox(width: 4),
                    Text('Foto Ulang',
                        style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3)),
                  ]),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xF2121212), Color(0xB3121212), Color(0x00121212)],
                  stops: [0, 0.5, 1],
                ),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: m.Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: headFont(size: 15, weight: FontWeight.w700, color: Colors.white, lineHeight: 20)),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.verified, size: 14, color: cBrandOrange),
                  const SizedBox(width: 4),
                  m.Text('JELAJAHKU',
                      style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3)),
                ]),
                const SizedBox(height: 4),
                m.Text('${latLngText(lat, lng)} (±${accuracy.round()}m)', style: monoFont(color: kSoftGrey)),
                const SizedBox(height: 12),
                m.Text(stampDate(at), style: monoFont(color: kSoftGrey)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
