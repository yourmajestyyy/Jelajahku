import 'package:flutter/material.dart' hide Text;
import '../brand.dart';
import '../theme.dart';
import '../tr.dart';

class _Page {
  final String photo, title, desc, overlayTitle, overlaySubtitle, button;
  final IconData overlayIcon;
  final String? xpChip;
  const _Page({
    required this.photo,
    required this.title,
    required this.desc,
    required this.overlayIcon,
    required this.overlayTitle,
    required this.overlaySubtitle,
    required this.button,
    this.xpChip,
  });
}

// Teks diambil persis dari Figma: "Onboarding 1 — Catat" dan "Onboarding 2 — Jelajahi".
const _pages = [
  _Page(
    photo: 'assets/images/onboarding_catat.png',
    title: 'Catat Setiap\nLangkah Perjalananmu',
    desc: 'Ambil foto langsung di lokasi dengan watermark koordinat GPS dan waktu yang sah sebagai rekam jejak eksplorasimu.',
    overlayIcon: Icons.my_location,
    overlayTitle: 'Bukti Kunjungan Asli',
    overlaySubtitle: 'Kamera + GPS terverifikasi otomatis',
    button: 'Lanjut',
  ),
  _Page(
    photo: 'assets/images/onboarding_jelajahi.png',
    title: 'Temukan Hidden\nGems & Komunitas',
    desc: 'Bagikan cerita perjalanan, ikuti penjelajah lain, dan bangun peta eksplorasi pribadimu di seluruh Indonesia.',
    overlayIcon: Icons.emoji_events,
    overlayTitle: 'Naik Level & Raih Badge',
    overlaySubtitle: 'Kumpulkan XP dari setiap destinasi',
    button: 'Mulai Jelajah',
    xpChip: '+150 XP',
  ),
];

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  bool get _last => _i == _pages.length - 1;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _next() {
    if (_last) {
      widget.onDone();
    } else {
      _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const JelajahLogo(height: 24),
                InkWell(
                  onTap: widget.onDone,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text('Lewati',
                        style: bodyFont(weight: FontWeight.w600, color: cMuted, lineHeight: 18, letterSpacing: 0.1)),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) => _PageView(_pages[i]),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              PageDots(count: _pages.length, index: _i),
              Material(
                color: cBtn,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _next,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(_pages[_i].button,
                          style: bodyFont(weight: FontWeight.w600, color: cOnBtn, lineHeight: 18, letterSpacing: 0.1)),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 18, color: cOnBtn),
                    ]),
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

class _PageView extends StatelessWidget {
  final _Page p;
  const _PageView(this.p);

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            OnboardingPhoto(
              asset: p.photo,
              overlay: PhotoOverlayCard(
                icon: p.overlayIcon,
                title: p.overlayTitle,
                subtitle: p.overlaySubtitle,
                trailing: p.xpChip == null
                    ? null
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: cXpChipBg, borderRadius: BorderRadius.circular(99)),
                        child: Text(p.xpChip!,
                            style: bodyFont(
                                size: 12, weight: FontWeight.w600, color: cXpChipText, lineHeight: 14, letterSpacing: 0.3)),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Text(p.title, style: headFont(size: 28, lineHeight: 34, letterSpacing: -0.5)),
            const SizedBox(height: 8),
            Text(p.desc, style: bodyFont(color: cMuted, lineHeight: 20)),
          ]),
        ),
      );
}
