import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'screens/public_profile.dart';
import 'social.dart';
import 'theme.dart';

/// Buka halaman peringkat penjelajah.
void openLeaderboard(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LeaderboardScreen()));
}

// ------------------------------------------------------------------- sinkron
/// Menyalin XP, level, dan jumlah tempat milikku ke dokumen profil,
/// supaya bisa dibaca orang lain untuk peringkat.
/// Panggil [start] sekali setelah login dan [stop] saat logout.
class LeaderboardSync {
  static bool _on = false;
  static String? _uid;
  static int? _lastXp, _lastCount;

  static void start() {
    if (_on) return;
    _on = true;
    appState.addListener(_push);
    _push();
  }

  static void stop() {
    if (!_on) return;
    appState.removeListener(_push);
    _on = false;
    _uid = null;
    _lastXp = null;
    _lastCount = null;
  }

  static Future<void> _push() async {
    final u = appState.user;
    if (u == null) return;
    if (_uid != u.uid) {
      _uid = u.uid;
      _lastXp = null;
      _lastCount = null;
    }
    final xp = appState.xp, n = appState.mine.length;
    if (xp == _lastXp && n == _lastCount) return;
    _lastXp = xp;
    _lastCount = n;
    try {
      await Social.user(u.uid).set(
        {'xp': xp, 'level': appState.level, 'placeCount': n},
        SetOptions(merge: true),
      );
    } catch (_) {
      _lastXp = null; // coba lagi di perubahan berikutnya
    }
  }
}

// --------------------------------------------------------------------- layar
class _Row {
  final String uid, name;
  final int xp, level, count;
  _Row(this.uid, this.name, this.xp, this.level, this.count);
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<List<_Row>> _f = _load();

  Future<List<_Row>> _load() async {
    final s = await FirebaseFirestore.instance
        .collection('users')
        .orderBy('xp', descending: true)
        .limit(30)
        .get();
    return s.docs.where((d) => (d.data()['visibility'] ?? 'public') != 'private').map((d) {
      final m = d.data();
      return _Row(
        d.id,
        (m['username'] ?? m['name'] ?? 'Penjelajah') as String,
        ((m['xp'] ?? 0) as num).toInt(),
        ((m['level'] ?? 1) as num).toInt(),
        ((m['placeCount'] ?? 0) as num).toInt(),
      );
    }).toList();
  }

  void _reload() => setState(() => _f = _load());

  String _rank(int i) => i == 0
      ? '🥇'
      : i == 1
          ? '🥈'
          : i == 2
              ? '🥉'
              : '#${i + 1}';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Peringkat Penjelajah')),
        body: FutureBuilder<List<_Row>>(
          future: _f,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done) {
              return Center(child: CircularProgressIndicator(color: cTeal));
            }
            if (s.hasError) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Gagal memuat: ${s.error}'),
                  TextButton(onPressed: _reload, child: const Text('Coba lagi')),
                ]),
              );
            }
            final list = s.data ?? [];
            if (list.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Belum ada data peringkat.\nSubmit tempat dulu, nanti kamu muncul di sini!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cMuted),
                  ),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: list.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: cBorder),
                itemBuilder: (_, i) {
                  final r = list[i];
                  final me = r.uid == Social.me;
                  return ListTile(
                    tileColor: me ? cTeal.withOpacity(0.15) : null,
                    leading: SizedBox(
                      width: 44,
                      child: Center(
                        child: Text(_rank(i), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      ),
                    ),
                    title: Text('@${r.name}${me ? ' (kamu)' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('Level ${r.level} · ${r.count} tempat'),
                    trailing: Text('${r.xp} XP', style: TextStyle(color: cTeal, fontWeight: FontWeight.w800)),
                    onTap: () => openProfile(context, r.uid, r.name),
                  );
                },
              ),
            );
          },
        ),
      );
}
