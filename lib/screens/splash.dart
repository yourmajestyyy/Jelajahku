import 'package:flutter/material.dart' hide Text;
import '../brand.dart';
import '../theme.dart';
import '../tr.dart';

/// Splash sesuai Figma: logo, tagline, progress, dan teks "Ketuk untuk mulai".
///
/// - [ready]: data awal (auth + prefs) sudah siap.
/// - [needsTap]: true saat pertama kali dibuka. Pengguna harus mengetuk untuk lanjut
///   ke onboarding (sesuai prototype Figma). Kalau false, splash lanjut sendiri.
class SplashScreen extends StatefulWidget {
  final bool ready;
  final bool needsTap;
  final VoidCallback onContinue;
  const SplashScreen({super.key, required this.ready, required this.needsTap, required this.onContinue});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _tryAdvance();
        })
        ..forward();
  bool _advanced = false;

  bool get _done => _c.isCompleted;
  bool get _waitingTap => _done && widget.ready && widget.needsTap;

  void _tryAdvance() {
    if (!mounted) return;
    if (_done && widget.ready && !widget.needsTap && !_advanced) {
      _advanced = true;
      widget.onContinue();
    } else {
      setState(() {}); // tampilkan teks "Ketuk..." bila perlu
    }
  }

  @override
  void didUpdateWidget(covariant SplashScreen old) {
    super.didUpdateWidget(old);
    if (widget.ready != old.ready || widget.needsTap != old.needsTap) {
      // Tunda sampai frame selesai: onContinue memanggil setState di induk.
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryAdvance());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_waitingTap && !_advanced) {
            _advanced = true;
            widget.onContinue();
          }
        },
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
            child: Column(children: [
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(99)),
                  child: Text(kVersionLabel,
                      style: bodyFont(size: 12, weight: FontWeight.w600, color: cMuted, lineHeight: 14, letterSpacing: 0.3)),
                ),
              ),
              Expanded(
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const JelajahLogo(height: 64),
                    const SizedBox(height: 16),
                    Text('Catat. Jelajahi. Bagikan.',
                        style: headFont(size: 17, weight: FontWeight.w700, lineHeight: 22, letterSpacing: -0.425)),
                  ]),
                ),
              ),
              AnimatedBuilder(
                animation: _c,
                builder: (_, __) => Column(mainAxisSize: MainAxisSize.min, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      width: 128,
                      height: 4,
                      color: cBorder,
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: Curves.easeInOut.transform(_c.value),
                        child: Container(color: cBrandOrange),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(_waitingTap ? 'Ketuk untuk mulai eksplorasi...' : 'Memuat...',
                      style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
