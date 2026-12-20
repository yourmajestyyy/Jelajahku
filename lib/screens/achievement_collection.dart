import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'achievement_detail.dart';

/// Koleksi achievement (dulu isi tab Profil). Dibuka dari kartu lencana di Profil.
class AchievementCollectionScreen extends StatefulWidget {
  const AchievementCollectionScreen({super.key});

  @override
  State<AchievementCollectionScreen> createState() => _AchievementCollectionState();
}

class _AchievementCollectionState extends State<AchievementCollectionScreen> {
  int _tab = 0;

  Widget _tabs() {
    const labels = ['Bertingkat', 'Spesial', 'Terkunci'];
    return Panel(
      padding: const EdgeInsets.all(4),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: _tab == i ? cTeal.withAlpha(60) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(labels[i],
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: _tab == i ? cTealLight : cMuted)),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _badgeGrid(List<Place> ps, List<SpecialBadge> list) {
    if (list.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Tidak ada lencana di sini.', style: TextStyle(color: cMuted))),
      );
    }
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.88,
      children: [
        for (final b in list)
          Builder(builder: (_) {
            final on = b.unlocked(ps);
            return Panel(
              padding: const EdgeInsets.all(8),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? b.color.withAlpha(45) : cBg,
                    border: Border.all(color: on ? b.color : cBorder, width: 1.5),
                    boxShadow: on ? [BoxShadow(color: b.color.withAlpha(90), blurRadius: 14)] : null,
                  ),
                  child: Icon(on ? b.icon : Icons.lock_outline, color: on ? b.color : cMuted),
                ),
                const SizedBox(height: 8),
                Text(b.title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(on ? 'Terbuka' : 'Terkunci',
                    style: TextStyle(fontSize: 11, color: on ? cGreen : cMuted)),
              ]),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Koleksi Achievement')),
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final ps = appState.mine;
          final tiered = achievements;
          final lockedTiers = achievements.where((a) => a.tierOf(ps) < 0).toList();
          final lockedBadges = specialBadges.where((b) => !b.unlocked(ps)).toList();
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            const LevelCard(),
            const SizedBox(height: 16),
            _tabs(),
            const SizedBox(height: 16),
              if (_tab == 0) ...[
                sectionTitle(Icons.workspace_premium, 'Pencapaian Bertingkat', trailing: '${tiered.length} kategori'),
                for (final a in tiered) _TierCard(a),
              ] else if (_tab == 1) ...[
                sectionTitle(Icons.auto_awesome, 'Lencana Spesial', color: cOrange),
                _badgeGrid(ps, specialBadges),
              ] else ...[
                sectionTitle(Icons.lock_outline, 'Belum Terbuka', color: cMuted),
                if (lockedTiers.isEmpty && lockedBadges.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Semua sudah terbuka!', style: TextStyle(color: cGreen))),
                  ),
                for (final a in lockedTiers) _TierCard(a),
                if (lockedBadges.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  _badgeGrid(ps, lockedBadges),
                ],
              ],
          ]);
        },
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  final Achievement a;
  const _TierCard(this.a);

  @override
  Widget build(BuildContext context) {
    final n = a.count(appState.mine);
    final t = a.tierFor(n);
    final hasNext = t + 1 < a.needs.length;
    final target = hasNext ? a.needs[t + 1] : a.needs.last;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AchievementDetailScreen(a))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: cBg, borderRadius: BorderRadius.circular(12)),
              child: Icon(a.icon, color: t >= 0 ? tierColors[t] : cMuted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Pill(t >= 0 ? 'Tier ${tierNames[t]} Aktif' : 'Belum Terbuka',
                    color: t >= 0 ? tierColors[t] : cMuted),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('$n', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text('/ $target ${a.unit}', style: TextStyle(fontSize: 11, color: cMuted)),
            ]),
          ]),
          const SizedBox(height: 10),
          Text(a.desc, style: TextStyle(fontSize: 13, color: cMuted)),
          const SizedBox(height: 12),
          GradBar(n / target),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (var i = 0; i < tierNames.length; i++) TierMedal(i, t),
          ]),
        ]),
      ),
    );
  }
}
