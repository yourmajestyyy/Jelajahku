import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../theme.dart';
import 'public_profile.dart';
import '../widgets.dart';
import 'achievement_detail.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _tab = 0;

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cCard,
        title: const Text('Keluar?'),
        content: const Text('Kamu harus masuk lagi untuk melanjutkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar', style: TextStyle(color: cDanger)),
          ),
        ],
      ),
    );
    if (ok == true) await FirebaseAuth.instance.signOut();
  }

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
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: appState,
          builder: (_, __) {
            final ps = appState.mine;
            final tiered = achievements;
            final lockedTiers = achievements.where((a) => a.tierOf(ps) < 0).toList();
            final lockedBadges = specialBadges.where((b) => !b.unlocked(ps)).toList();
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              Row(children: [
                const Expanded(
                  child: Text('Koleksi Achievement',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: 'Ganti tema',
                  onPressed: () => isDark.value = !isDark.value,
                  icon: Icon(isDark.value ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: cMuted),
                ),
                IconButton(onPressed: _logout, icon: Icon(Icons.logout, color: cMuted)),
              ]),
              const SizedBox(height: 8),
              Panel(
                child: Row(children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: cTeal,
                    child: Text(initial(appState.userName),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(appState.userName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(appState.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: cMuted)),
                    ]),
                  ),
                  Pill('${appState.streak} Hari', color: cOrange, icon: Icons.local_fire_department),
                ]),
              ),
              const SizedBox(height: 12),
              LevelCard(),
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
              const SizedBox(height: 20),
              FilledButton.icon(
                style: tealStyle(),
                onPressed: () => openProfile(context, appState.user!.uid, appState.userName),
                icon: const Icon(Icons.person_outline, size: 20),
                label: const Text('Profil publik, username, dan privasi'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
  icon: const Icon(Icons.language, size: 20),
  label: Text('${tr('Bahasa')}: ${langNames[lang.value]}'),
  onPressed: () => showModalBottomSheet(
    context: context,
    builder: (c) => ListView(children: [
      for (final e in langNames.entries)
        ListTile(
          title: Text(e.value),
          trailing: e.key == lang.value ? Icon(Icons.check, color: cTeal) : null,
          onTap: () {
            lang.value = e.key;
            Navigator.pop(c);
          },
        ),
    ]),
  ),
),
              const SizedBox(height: 10),
              OutlinedButton.icon(
              style: ghostStyle(color: cDanger),
                onPressed: _logout,
                icon: const Icon(Icons.logout, size: 20),
                label: const Text('Keluar'),
              ),
            ]);
          },
        ),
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
