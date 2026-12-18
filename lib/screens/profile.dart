import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'achievements.dart';
import 'public_profile.dart';

/// Muncul sambil naik; [i] mengatur urutan.
class _Rise extends StatelessWidget {
  final int i;
  final Widget child;
  const _Rise(this.i, this.child);

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 350 + i * 120),
        curve: Curves.easeOutCubic,
        child: child,
        builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: c)),
      );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Kamu harus masuk lagi untuk melanjutkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok == true) await FirebaseAuth.instance.signOut();
  }

  Widget _card(Widget child) => Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 14, offset: Offset(0, 4))],
        ),
        child: Material(type: MaterialType.transparency, child: child),
      );

  Widget _num(int n, String label) => Expanded(
        child: _card(Column(children: [
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: n),
            duration: const Duration(milliseconds: 900),
            builder: (_, v, __) =>
                Text('$v', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kOrange)),
          ),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ])),
      );

  Widget _title(String t) => Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk));

  void _push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profil Saya')),
        body: AnimatedBuilder(
          animation: appState,
          builder: (context, _) {
            final maxN = categories.map(appState.countIn).fold<int>(1, (a, b) => b > a ? b : a);
            final top = appState.topCategory;
            return ListView(padding: const EdgeInsets.only(bottom: 100), children: [
              _Rise(
                0,
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [kOrange, kOrangeDark]),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.white,
                      child: Text(initial(appState.userName),
                          style: const TextStyle(fontSize: 30, color: kOrange, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(appState.userName,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                        Text(appState.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 6),
                        Text('Level ${appState.points ~/ 50 + 1}, ${top?.type ?? 'Penjelajah Baru'}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ]),
                ),
              ),
              _Rise(
                1,
                Row(children: [
                  _num(appState.mine.length, 'Dikunjungi'),
                  _num(appState.unlocked, 'Lencana'),
                  _num(appState.points, 'Total poin'),
                ]),
              ),
              _Rise(
                2,
                _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: _title('Ringkasan pencapaian')),
                    TextButton(
                      onPressed: () => _push(context, Scaffold(appBar: AppBar(), body: const AchievementScreen())),
                      child: const Text('Lihat semua'),
                    ),
                  ]),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final a in achievements)
                        Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: Tooltip(
                            message: a.title,
                            child: CircleAvatar(
                              radius: 28,
                              backgroundColor: a.tier(appState.mine) < 0 ? Colors.black12 : tierColors[a.tier(appState.mine)],
                              child: Icon(a.icon, color: Colors.white),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ])),
              ),
              _Rise(
                3,
                _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _title('Sebaran kategori'),
                  for (final c in categories)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(children: [
                        Icon(c.icon, size: 20, color: c.color),
                        const SizedBox(width: 8),
                        SizedBox(width: 64, child: Text(c.name)),
                        Expanded(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: appState.countIn(c) / maxN),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, __) => LinearProgressIndicator(
                                value: v, minHeight: 8, color: c.color, backgroundColor: Colors.black12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${appState.countIn(c)}'),
                      ]),
                    ),
                ])),
              ),
              _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _title('Aktivitas terbaru'),
                if (appState.mine.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Belum ada. Tambah tempat pertamamu.')),
                for (final p in appState.mine.take(3))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(p.category.icon, color: p.category.color),
                    title: Text(p.name),
                    subtitle: Text('${fmtDate(p.date)}, +10 poin'),
                  ),
              ])),
              _card(Column(children: [
                ListTile(
                  leading: const Icon(Icons.manage_accounts_outlined),
                  title: const Text('Profil publik dan bio'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openProfile(context, appState.user!.uid, appState.userName),
                ),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Keluar akun', style: TextStyle(color: Colors.red)),
                  onTap: () => _logout(context),
                ),
              ])),
            ]);
          },
        ),
      );
}
