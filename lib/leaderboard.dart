import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text;
import 'data.dart';
import 'screens/feed_common.dart';
import 'screens/public_profile.dart';
import 'social.dart';
import 'theme.dart';
import 'tr.dart';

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

/// Peringkat Komunitas (desain Figma). Data peringkat saat ini hanya "Semua Waktu";
/// tab Minggu Ini / Bulan Ini butuh riwayat XP per periode, jadi belum aktif.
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

  String _n(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  void _soon(String what) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$what segera hadir')));

  Widget _seg(String label, bool on, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? cSurface : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(label,
                style: bodyFont(size: 13, weight: FontWeight.w700, color: on ? cText : cMuted)),
          ),
        ),
      );

  Widget _tile(_Row r, int i) {
    final me = r.uid == Social.me;
    final first = i == 0;
    final dark = isDark.value;
    final accent = dark ? cXpChipText : const Color(0xFF852400);
    return GestureDetector(
      onTap: () => openProfile(context, r.uid, r.name),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: first ? (dark ? cXpChipBg : const Color(0xFFFFEDE7)) : (me ? cCard : cSurface),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: first ? cBrandOrange : cBorder),
        ),
        child: Row(children: [
          SizedBox(
            width: 32,
            child: Text('${i + 1}',
                textAlign: TextAlign.center,
                style: headFont(size: 18, weight: FontWeight.w800, color: first ? accent : cText)),
          ),
          const SizedBox(width: 8),
          InitialAvatar(r.name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${r.name}${me ? ' (Kamu)' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: headFont(size: 15, weight: FontWeight.w700, lineHeight: 20)),
              Text('Level ${r.level} • ${r.count} tempat',
                  style: bodyFont(size: 12, color: first ? accent : cMuted)),
            ]),
          ),
          const SizedBox(width: 8),
          Text('${_n(r.xp)} XP',
              style: headFont(size: 15, weight: FontWeight.w800, color: first ? accent : cText)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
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
                  Expanded(child: Text('Peringkat Komunitas', style: headFont(size: 18, lineHeight: 24))),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Container(
              height: 40,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: cCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cBorder),
              ),
              child: Row(children: [
                _seg('Semua Waktu', true, () {}),
                _seg('Minggu Ini', false, () => _soon('Peringkat mingguan')),
                _seg('Bulan Ini', false, () => _soon('Peringkat bulanan')),
              ]),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<_Row>>(
              future: _f,
              builder: (_, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator(color: cBrandOrange));
                }
                if (s.hasError) {
                  return Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('Gagal memuat: ${s.error}', textAlign: TextAlign.center),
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
                        style: bodyFont(size: 14, color: cMuted),
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _tile(list[i], i),
                  ),
                );
              },
            ),
          ),
        ]),
      );
}
