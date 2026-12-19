import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'theme.dart';
import 'widgets.dart';

/// Buka halaman statistik pribadi.
void openStats(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StatsScreen()));
}

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  static const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );

  Widget _tile(IconData i, String v, String l, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cBorder),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, color: c),
            const SizedBox(height: 8),
            Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(l, style: TextStyle(fontSize: 12, color: cMuted)),
          ]),
        ),
      );

  Widget _bar(String label, int n, int max, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          SizedBox(width: 72, child: Text(label, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: max == 0 ? 0 : n / max,
                minHeight: 10,
                color: c,
                backgroundColor: cBorder,
              ),
            ),
          ),
          SizedBox(width: 32, child: Text('$n', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
      );

  String _favorite(List<Place> ps) {
    if (ps.isEmpty) return '-';
    final m = <String, int>{};
    for (final p in ps) {
      m[p.category.name] = (m[p.category.name] ?? 0) + 1;
    }
    return (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  String _summary() {
    final a = appState;
    return '🧭 Jelajahku — @${a.userName}\n'
        'Level ${a.level} · ${a.levelTitle}\n'
        '${a.mine.length} tempat · ${a.categoriesUsed} kategori · ${a.verifiedCount} terverifikasi GPS\n'
        'Streak ${a.streak} hari · ${a.badgeCount} badge\n'
        '#Jelajahku';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Statistik Saya')),
        body: AnimatedBuilder(
          animation: appState,
          builder: (_, __) {
            final a = appState;
            final ps = a.mine;

            final groups = [
              for (final g in catGroups) (g, ps.where((p) => p.category.group == g).length),
            ];
            final maxGroup = groups.fold<int>(0, (m, e) => e.$2 > m ? e.$2 : m);

            final now = DateTime.now();
            final months = [
              for (var i = 5; i >= 0; i--)
                () {
                  final d = DateTime(now.year, now.month - i);
                  final n = ps.where((p) => p.date.year == d.year && p.date.month == d.month).length;
                  return (_bulan[d.month - 1], n);
                }(),
            ];
            final maxMonth = months.fold<int>(0, (m, e) => e.$2 > m ? e.$2 : m);

            return ListView(padding: const EdgeInsets.all(16), children: [
              // level
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cBorder),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Level ${a.level} · ${a.levelTitle}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: a.xpInLevel / AppState.xpPerLevel,
                      minHeight: 12,
                      color: cTeal,
                      backgroundColor: cBorder,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('${a.xpInLevel} / ${AppState.xpPerLevel} XP menuju level berikutnya · total ${a.xp} XP',
                      style: TextStyle(fontSize: 12, color: cMuted)),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                _tile(Icons.place, '${ps.length}', 'Tempat', cTeal),
                const SizedBox(width: 12),
                _tile(Icons.local_fire_department, '${a.streak}', 'Streak (hari)', cOrange),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _tile(Icons.category, '${a.categoriesUsed}', 'Kategori', cTealLight),
                const SizedBox(width: 12),
                _tile(Icons.verified, '${a.verifiedCount}', 'Terverifikasi GPS', cGreen),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _tile(Icons.military_tech, '${a.badgeCount}', 'Badge', cOrange),
                const SizedBox(width: 12),
                _tile(Icons.favorite, _favorite(ps), 'Kategori favorit', cTeal),
              ]),

              _title('Per jenis petualangan'),
              if (ps.isEmpty)
                Text('Belum ada data. Submit tempat pertamamu!', style: TextStyle(color: cMuted))
              else
                for (final g in groups) _bar(g.$1.short, g.$2, maxGroup, g.$1.color),

              _title('Aktivitas 6 bulan terakhir'),
              for (final m in months) _bar(m.$1, m.$2, maxMonth, cTeal),

              const SizedBox(height: 24),
              FilledButton.icon(
                style: tealStyle(),
                icon: const Icon(Icons.ios_share),
                label: const Text('Salin ringkasan untuk dibagikan'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _summary()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('Ringkasan disalin, tinggal tempel!')));
                  }
                },
              ),
            ]);
          },
        ),
      );
}
