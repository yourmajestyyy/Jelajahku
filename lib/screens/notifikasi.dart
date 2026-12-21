import 'package:flutter/material.dart' hide Text;
import '../data.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart';
import 'achievement_collection.dart';
import 'detail_tempat.dart';

/// Notifikasi. Isi saat ini dibentuk dari aktivitas akunmu sendiri (XP dari kunjungan dan
/// lencana yang terbuka). Notifikasi suka, komentar, dan pengikut butuh layanan di server
/// (belum ada), jadi belum muncul di sini.
/// Catatan: frame Notifications di Figma belum sempat diperiksa; tampilan mengikuti gaya layar lainnya.
class NotifikasiScreen extends StatelessWidget {
  const NotifikasiScreen({super.key});

  Widget _item({
    required IconData icon,
    required String title,
    required String sub,
    String? trailing,
    VoidCallback? onTap,
  }) {
    final dark = isDark.value;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cBorder),
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: dark ? cXpChipBg : const Color(0xFFFFDBD0), shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: dark ? cXpChipText : const Color(0xFF852400)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: bodyFont(size: 14, weight: FontWeight.w700, lineHeight: 19)),
              const SizedBox(height: 2),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyFont(size: 12, color: cMuted)),
            ]),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Text(trailing, style: bodyFont(size: 12, weight: FontWeight.w800, color: cLink)),
          ],
        ]),
      ),
    );
  }

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Text(t, style: headFont(size: 16, weight: FontWeight.w700, lineHeight: 22)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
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
                Expanded(child: Text('Notifikasi', style: headFont(size: 18, lineHeight: 24))),
              ]),
            ),
          ),
        ),
        Expanded(
          child: AnimatedBuilder(
            animation: appState,
            builder: (_, __) {
              final recent = [...appState.mine]..sort((a, b) => b.date.compareTo(a.date));
              final unlocked = <Widget>[];
              for (final a in achievements) {
                final t = a.tierOf(appState.mine);
                if (t < 0) continue;
                unlocked.add(_item(
                  icon: a.icon,
                  title: 'Lencana ${tierNames[t]} ${a.title} terbuka',
                  sub: '${a.count(appState.mine)} ${a.unit}',
                  trailing: '+${tierXp[t]} XP',
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementCollectionScreen())),
                ));
              }
              if (recent.isEmpty && unlocked.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.notifications_none, size: 56, color: cMuted),
                      const SizedBox(height: 12),
                      Text('Belum ada notifikasi', style: headFont(size: 17, lineHeight: 22)),
                      const SizedBox(height: 4),
                      Text('Tandai tempat pertamamu dan kabar XP serta lencana akan muncul di sini.',
                          textAlign: TextAlign.center, style: bodyFont(size: 14, color: cMuted)),
                    ]),
                  ),
                );
              }
              return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
                if (recent.isNotEmpty) ...[
                  _head('Terbaru'),
                  for (final p in recent.take(5))
                    _item(
                      icon: p.category.icon,
                      title: 'Kunjungan ke ${p.name} tercatat',
                      sub: '${timeAgo(p.date)} · ${p.verified ? 'Verified Visit' : 'Mode Uji'}',
                      trailing: '+50 XP',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p))),
                    ),
                ],
                if (unlocked.isNotEmpty) ...[
                  _head('Lencana'),
                  ...unlocked,
                ],
                const SizedBox(height: 8),
                Text('Notifikasi suka, komentar, dan pengikut baru segera hadir.',
                    textAlign: TextAlign.center, style: bodyFont(size: 12, color: cMuted)),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}
