import 'package:flutter/material.dart';
import '../data.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_tempat.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final Stream<List<Place>> _feed = Repo.feed();
  final _q = TextEditingController();
  String? group;

  @override
  void initState() {
    super.initState();
    _q.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Widget _chip(String label, String? value) {
    final on = group == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => group = value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: on ? cTeal : cCard,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? cTeal : cBorder),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? Colors.white : cMuted)),
        ),
      ),
    );
  }

  void _open(Place p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const BrandBar('Jelajah'),
          Expanded(
            child: StreamBuilder<List<Place>>(
              stream: _feed,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Panel(
                      borderColor: cDanger,
                      child: Text('Gagal memuat komunitas: ${snap.error}', style: const TextStyle(color: cDanger)),
                    ),
                  );
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator(color: cTealLight));
                }
                final q = _q.text.trim().toLowerCase();
                final items = snap.data!.where((p) {
                  final okG = group == null || p.category.group.name == group;
                  final okQ = q.isEmpty ||
                      p.name.toLowerCase().contains(q) ||
                      p.userName.toLowerCase().contains(q) ||
                      p.category.name.toLowerCase().contains(q);
                  return okG && okQ;
                }).toList();

                final counts = <String, int>{};
                final names = <String, String>{};
                for (final p in items) {
                  counts[p.uid] = (counts[p.uid] ?? 0) + 1;
                  names[p.uid] = p.userName;
                }
                final top = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

                return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _q,
                      decoration: inset('Cari tempat atau penjelajah...', icon: Icons.search)
                          .copyWith(fillColor: cCard),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _chip('Semua', null),
                        for (final g in catGroups) _chip(g.short, g.name),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text('Belum ada tempat yang cocok.', style: TextStyle(color: cMuted)),
                      ),
                    )
                  else ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: sectionTitle(Icons.trending_up, 'Sedang Populer', trailing: 'Terbaru'),
                    ),
                    SizedBox(
                      height: 230,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: items.length > 8 ? 8 : items.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _Hero(items[i], onTap: () => _open(items[i])),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: sectionTitle(Icons.emoji_events, 'Penjelajah Teratas', trailing: 'Terbaru', color: cOrange),
                    ),
                    SizedBox(
                      height: 68,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: top.length > 6 ? 6 : top.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final e = top[i];
                          final n = names[e.key] ?? 'Penjelajah';
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: cCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: cBorder),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: i == 0 ? cOrange : cTeal,
                                child: Text('${i + 1}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('@$n', style: const TextStyle(fontWeight: FontWeight.w800)),
                                  Text('${e.value} Tempat Baru',
                                      style: const TextStyle(fontSize: 12, color: cTealLight)),
                                ],
                              ),
                              const SizedBox(width: 6),
                            ]),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: sectionTitle(Icons.near_me, 'Tempat Terbaru', trailing: '${items.length} tempat', color: cGreen),
                    ),
                    for (final p in items)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: _Row(p, onTap: () => _open(p)),
                      ),
                  ],
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final Place p;
  final VoidCallback onTap;
  const _Hero(this.p, {required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 270,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            p.photo != null
                ? Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true)
                : Container(color: cCard),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, cBg.withAlpha(240)],
                  stops: const [0.35, 1],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Pill(p.category.name,
                  color: p.category.group.color, icon: p.category.icon, bg: Colors.black.withAlpha(150)),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.person, size: 14, color: cOrange),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('@${p.userName} · ${timeAgo(p.date)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: cMuted)),
                  ),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(p.verified ? Icons.verified : Icons.science_outlined,
                      size: 13, color: p.verified ? cGreen : cMuted),
                  const SizedBox(width: 4),
                  Text(p.verified ? 'Lokasi terverifikasi' : 'Mode uji',
                      style: TextStyle(fontSize: 11.5, color: p.verified ? cGreen : cMuted)),
                ]),
              ]),
            ),
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  final Place p;
  final VoidCallback onTap;
  const _Row(this.p, {required this.onTap});

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 84,
              height: 84,
              child: p.photo != null
                  ? Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true)
                  : Container(color: cBg),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Pill(p.category.name, color: p.category.group.color, icon: p.category.icon),
              const SizedBox(height: 6),
              Text(p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('@${p.userName} · ${fmtDate(p.date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: cMuted)),
            ]),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: cBg),
            child: const Icon(Icons.chevron_right, color: cMuted),
          ),
        ]),
      );
}
