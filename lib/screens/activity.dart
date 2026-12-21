import 'package:flutter/material.dart' hide Text;
import '../data.dart';
import '../leaderboard.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart';
import 'achievement_collection.dart';
import 'detail_tempat.dart';

/// Aktivitas & XP (desain Figma): level, statistik, tantangan aktif, dan riwayat aktivitas.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  String _n(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  Widget _bar(double v, {double h = 10}) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Stack(children: [
          Container(height: h, color: cBorder),
          FractionallySizedBox(
            widthFactor: v.clamp(0.0, 1.0),
            child: Container(height: h, color: cBrandOrange),
          ),
        ]),
      );

  Widget _stat(String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: cSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cBorder),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(value, style: headFont(size: 20, weight: FontWeight.w700, lineHeight: 26)),
            const SizedBox(height: 2),
            Text(label, style: bodyFont(size: 13, color: cMuted)),
          ]),
        ),
      );

  Widget _head(String t, {String? action, VoidCallback? onAction}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(child: Text(t, style: headFont(size: 18, weight: FontWeight.w700, lineHeight: 24))),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action, style: bodyFont(size: 13, weight: FontWeight.w700, color: cLink)),
            ),
        ]),
      );

  Widget _levelCard() {
    final per = AppState.xpPerLevel;
    final inLv = appState.xpInLevel;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder),
      ),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('LEVEL EXPLORER',
                  style: bodyFont(size: 12, weight: FontWeight.w600, color: cMuted, letterSpacing: 0.6)),
              const SizedBox(height: 2),
              Text('Level ${appState.level}', style: headFont(size: 30, lineHeight: 36)),
              Text(appState.levelTitle, style: bodyFont(size: 13, color: cMuted)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${_n(appState.xp)} XP', style: headFont(size: 22, color: cLink, lineHeight: 28)),
            Text('${per - inLv} XP ke Lv.${appState.level + 1}', style: bodyFont(size: 12, color: cMuted)),
          ]),
        ]),
        const SizedBox(height: 14),
        _bar(inLv / per, h: 12),
      ]),
    );
  }

  /// Tantangan = achievement yang paling dekat ke tier berikutnya.
  List<(Achievement, int, int)> _challenges() {
    final out = <(Achievement, int, int, double)>[];
    for (final a in achievements) {
      final n = a.count(appState.mine);
      final t = a.tierFor(n);
      if (t + 1 >= a.needs.length) continue;
      final target = a.needs[t + 1];
      out.add((a, n, target, n / target));
    }
    out.sort((x, y) => y.$4.compareTo(x.$4));
    return [for (final e in out.take(2)) (e.$1, e.$2, e.$3)];
  }

  Widget _challenge(BuildContext context, Achievement a, int n, int target) {
    final t = a.tierFor(n);
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementCollectionScreen())),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                  color: isDark.value ? cXpChipBg : const Color(0xFFFFDBD0),
                  borderRadius: BorderRadius.circular(99)),
              child: Text('Menuju ${tierNames[t + 1]}',
                  style: bodyFont(
                      size: 12, weight: FontWeight.w700, color: isDark.value ? cXpChipText : const Color(0xFF852400))),
            ),
            const Spacer(),
            Text('$n / $target ${a.unit}', style: bodyFont(size: 13, weight: FontWeight.w700, color: cMuted)),
          ]),
          const SizedBox(height: 12),
          Text(a.title, style: headFont(size: 17, weight: FontWeight.w700, lineHeight: 22)),
          const SizedBox(height: 10),
          _bar(n / target),
        ]),
      ),
    );
  }

  Widget _history(BuildContext context, Place p) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p))),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: isDark.value ? cXpChipBg : const Color(0xFFFFDBD0), shape: BoxShape.circle),
              child: Icon(p.category.icon, size: 20, color: isDark.value ? cXpChipText : const Color(0xFF852400)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headFont(size: 15, weight: FontWeight.w700, lineHeight: 20)),
                Text('${timeAgo(p.date)} · ${p.verified ? 'Verified Visit' : 'Mode Uji'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: bodyFont(size: 12, color: cMuted)),
              ]),
            ),
            const SizedBox(width: 8),
            Text('+50 XP', style: bodyFont(size: 13, weight: FontWeight.w800, color: cLink)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final recent = [...appState.mine]..sort((a, b) => b.date.compareTo(a.date));
          final ch = _challenges();
          return Column(children: [
            Container(
              decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(children: [
                    Expanded(child: Text('Aktivitas & XP', style: headFont(size: 24, lineHeight: 30))),
                    GestureDetector(
                      onTap: () => openLeaderboard(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isDark.value ? cXpChipBg : const Color(0xFFFFDBD0),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text('Leaderboard',
                            style: bodyFont(
                                size: 13,
                                weight: FontWeight.w700,
                                color: isDark.value ? cXpChipText : const Color(0xFF852400))),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
                _levelCard(),
                const SizedBox(height: 16),
                Row(children: [
                  _stat('${appState.mine.length}', 'Tempat'),
                  const SizedBox(width: 12),
                  _stat('${appState.categoriesUsed}', 'Kategori'),
                  const SizedBox(width: 12),
                  _stat('${appState.badgeCount}', 'Badge'),
                ]),
                const SizedBox(height: 24),
                _head('Tantangan Aktif',
                    action: 'Semua Badge',
                    onAction: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const AchievementCollectionScreen()))),
                if (ch.isEmpty)
                  Text('Semua tier tertinggi sudah tercapai. Keren!', style: bodyFont(size: 14, color: cMuted))
                else
                  for (final c in ch) _challenge(context, c.$1, c.$2, c.$3),
                const SizedBox(height: 12),
                _head('Riwayat Aktivitas'),
                if (recent.isEmpty)
                  Text('Belum ada aktivitas. Tandai tempat pertamamu lewat tombol + di tengah.',
                      style: bodyFont(size: 14, color: cMuted))
                else
                  for (final p in recent.take(6)) _history(context, p),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
