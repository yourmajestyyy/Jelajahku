import 'package:flutter/material.dart' hide Text;
import '../data.dart';
import '../theme.dart';
import '../tr.dart';
import 'achievement_detail.dart';

/// Lencana Pencapaian (desain Figma): chip filter tier + grid 2 kolom.
/// Dibuka dari kartu lencana di Profil dan dari "Semua Badge" di Aktivitas.
class AchievementCollectionScreen extends StatefulWidget {
  const AchievementCollectionScreen({super.key});

  @override
  State<AchievementCollectionScreen> createState() => _AchievementCollectionState();
}

class _AchievementCollectionState extends State<AchievementCollectionScreen> {
  // 0 = Semua, 1..5 = tier Perunggu..Berlian, 6 = Spesial
  int _f = 0;

  Widget _chip(String label, int idx) {
    final on = _f == idx;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _f = idx),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? cBtn : cCard,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? cBtn : cBorder),
          ),
          child: Text(label,
              style: bodyFont(size: 13, weight: FontWeight.w600, color: on ? Colors.white : cText)),
        ),
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required bool unlocked,
    required String pill,
    required Color pillColor,
    required String title,
    required String sub,
    VoidCallback? onTap,
  }) {
    final dark = isDark.value;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        decoration: BoxDecoration(
          color: cCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cBorder),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: unlocked ? (dark ? cXpChipBg : const Color(0xFFFFDBD0)) : cBorder,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 26, color: unlocked ? cBrandOrange : cMuted),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(color: pillColor.withAlpha(45), borderRadius: BorderRadius.circular(99)),
            child: Text(pill, style: bodyFont(size: 12, weight: FontWeight.w700, color: pillColor)),
          ),
          const SizedBox(height: 8),
          Text(title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: headFont(size: 15, weight: FontWeight.w700, lineHeight: 20)),
          const SizedBox(height: 4),
          Text(sub,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: bodyFont(size: 12, color: cMuted)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = ['Semua', ...tierNames, 'Spesial'];
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final ps = appState.mine;
          final cards = <Widget>[];

          if (_f != 6) {
            for (final a in achievements) {
              final n = a.count(ps);
              final t = a.tierFor(n);
              if (_f != 0 && t != _f - 1) continue;
              final hasNext = t + 1 < a.needs.length;
              cards.add(_card(
                icon: a.icon,
                unlocked: t >= 0,
                pill: t >= 0 ? tierNames[t] : 'Terkunci',
                pillColor: t >= 0 ? tierColors[t] : cMuted,
                title: a.title,
                sub: hasNext ? '$n / ${a.needs[t + 1]} ${a.unit}' : '$n ${a.unit}',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AchievementDetailScreen(a))),
              ));
            }
          }
          if (_f == 0 || _f == 6) {
            for (final b in specialBadges) {
              final ok = b.unlocked(ps);
              cards.add(_card(
                icon: b.icon,
                unlocked: ok,
                pill: ok ? 'Spesial' : 'Terkunci',
                pillColor: ok ? b.color : cMuted,
                title: b.title,
                sub: b.desc,
              ));
            }
          }

          return Column(children: [
            Container(
              decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: cCard, shape: BoxShape.circle),
                        child: Icon(Icons.arrow_back, size: 22, color: cText),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Lencana Pencapaian', style: headFont(size: 18, lineHeight: 24))),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SizedBox(
                height: 34,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: [for (var i = 0; i < labels.length; i++) _chip(labels[i], i)],
                ),
              ),
            ),
            Expanded(
              child: cards.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text('Belum ada lencana di tier ini.',
                            textAlign: TextAlign.center, style: bodyFont(size: 14, color: cMuted)),
                      ),
                    )
                  : GridView.count(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.8,
                      children: cards,
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
