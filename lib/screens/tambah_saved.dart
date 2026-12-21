import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../tr.dart';
import 'peta.dart';
import 'tambah_views.dart' show kGpsOkBg, kGpsOkText;

/// Layar "Kunjungan Terverifikasi!" setelah tempat tersimpan.
class VisitSavedScreen extends StatelessWidget {
  final String placeName;
  final int xpGained;
  final bool shared;
  const VisitSavedScreen({super.key, required this.placeName, required this.xpGained, required this.shared});

  void _go(BuildContext context, int tab) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    shellTab.value = tab;
  }

  /// Peta Eksplorasiku sekarang layar sendiri (dibuka dari Profil), bukan tab.
  void _openMap(BuildContext context) {
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute(builder: (_) => const MapScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(context, 2);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(color: kGpsOkBg, shape: BoxShape.circle),
                        child: const Icon(Icons.verified, size: 42, color: kGpsOkText),
                      ),
                      const SizedBox(height: 16),
                      Text('Kunjungan Terverifikasi!',
                          textAlign: TextAlign.center,
                          style: headFont(size: 24, lineHeight: 30, letterSpacing: -0.4)),
                      const SizedBox(height: 4),
                      ValueListenableBuilder<int>(
                        valueListenable: trTick,
                        builder: (_, __, ___) => m.Text.rich(
                          TextSpan(children: [
                            TextSpan(text: placeName),
                            TextSpan(
                                text: ' ${tr('berhasil dicatat ke peta eksplorasimu')}'
                                    '${shared ? ' ${tr('dan dibagikan ke feed komunitas.')}' : '.'}'),
                          ]),
                          textAlign: TextAlign.center,
                          style: bodyFont(color: cMuted, lineHeight: 20),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _XpCard(xpGained: xpGained),
                    ]),
                  ),
                ),
              ),
              FilledButton(
                style: tealStyle(h: 48),
                onPressed: () => _go(context, 2),
                child: Text('Lihat di Home Feed',
                    style: bodyFont(weight: FontWeight.w600, color: cOnBtn, lineHeight: 18, letterSpacing: 0.1)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: cCard,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: cBorder)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openMap(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Center(
                        child: Text('Buka My Map',
                            style: bodyFont(weight: FontWeight.w600, lineHeight: 18, letterSpacing: 0.1)),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _XpCard extends StatelessWidget {
  final int xpGained;
  const _XpCard({required this.xpGained});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final a = appState;
          final frac = (a.xpInLevel / AppState.xpPerLevel).clamp(0.0, 1.0).toDouble();
          return Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: cCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cBorder),
            ),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Total XP Diperoleh',
                    style: bodyFont(weight: FontWeight.w600, lineHeight: 18, letterSpacing: 0.1)),
                m.Text('+$xpGained XP',
                    style: headFont(size: 20, weight: FontWeight.w700, color: cLink, lineHeight: 26, letterSpacing: -0.25)),
              ]),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                m.Text('Level ${a.level} • ${a.levelTitle}',
                    style: bodyFont(size: 12, weight: FontWeight.w600, color: cMuted, lineHeight: 16, letterSpacing: 0.2)),
                m.Text('${a.xpInLevel} / ${AppState.xpPerLevel} XP',
                    style: bodyFont(size: 12, weight: FontWeight.w600, lineHeight: 16, letterSpacing: 0.2)),
              ]),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  height: 10,
                  color: cBorder,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: frac,
                    child: Container(color: cBrandOrange),
                  ),
                ),
              ),
            ]),
          );
        },
      );
}
