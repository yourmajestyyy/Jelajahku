import 'package:flutter/material.dart' hide Text;
import 'tr.dart';
import 'theme.dart';

/// Label versi yang tampil di Splash (sesuai Figma).
const kVersionLabel = 'v1.0.0';

const kLogoAsset = 'assets/images/logo_jelajahku.png';
const kLogoDarkAsset = 'assets/images/logo_jelajahku_dark.png';

/// Logo Jelajahku (varian terang/gelap mengikuti tema). Kalau file belum ditaruh di
/// `assets/images/`, otomatis jatuh ke logo teks supaya aplikasi tidak error.
class JelajahLogo extends StatelessWidget {
  final double height;
  const JelajahLogo({super.key, this.height = 32});

  @override
  Widget build(BuildContext context) => Image.asset(
        isDark.value ? kLogoDarkAsset : kLogoAsset,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Text.rich(
          TextSpan(children: [
            TextSpan(text: 'Jelajah', style: TextStyle(color: cText)),
            const TextSpan(text: 'ku', style: TextStyle(color: cBrandOrange)),
          ]),
          style: headFont(size: height * 0.62, weight: FontWeight.w800, letterSpacing: -0.4),
        ),
      );
}

/// Foto onboarding dengan sudut membulat 20, rasio 3:4, dan kartu overlay di bawah.
/// Kalau foto belum ada, tampil kotak gelap polos.
class OnboardingPhoto extends StatelessWidget {
  final String asset;
  final Widget overlay;
  const OnboardingPhoto({super.key, required this.asset, required this.overlay});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 3 / 4,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(fit: StackFit.expand, children: [
            Container(color: const Color(0xFF121212)),
            Image.asset(asset, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            Positioned(left: 12, right: 12, bottom: 12, child: overlay),
          ]),
        ),
      );
}

/// Kartu gelap transparan di atas foto (ikon + dua baris teks + slot kanan opsional).
class PhotoOverlayCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Widget? trailing;
  const PhotoOverlayCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: cOverlay, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, size: 20, color: cBrandOrange),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 16, letterSpacing: 0.2)),
              Text(subtitle,
                  style: bodyFont(size: 12, color: const Color(0xFFC7C6CA), lineHeight: 16, letterSpacing: 0.1)),
            ]),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ]),
      );
}

/// Titik indikator halaman: yang aktif memanjang 24x8 berwarna oranye.
class PageDots extends StatelessWidget {
  final int count, index;
  const PageDots({super.key, required this.count, required this.index});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: EdgeInsets.only(right: i == count - 1 ? 0 : 4),
            width: i == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? cBrandOrange : cBorder,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ]);
}
