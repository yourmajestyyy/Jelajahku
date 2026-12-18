import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_tempat.dart';
import 'tambah.dart';
import 'feed_sosial.dart';

class JournalView extends StatelessWidget {
  const JournalView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: AnimatedBuilder(
              animation: appState,
              builder: (_, __) {
                final ps = appState.mine;
                return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                  LevelCard(),
                  const SizedBox(height: 12),
                  Panel(
                    child: Row(children: [
                      Stat('Tempat', '${ps.length}'),
                      Stat('Kategori', '${appState.categoriesUsed}', color: cTealLight),
                      Stat('Hari Beruntun', '${appState.streak}', color: cOrange),
                      Stat('Total XP', '${appState.xp}', color: cGreen),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  sectionTitle(Icons.menu_book, 'Jurnal Terbaru', trailing: '${ps.length} tempat'),
                  if (appState.error != null)
                    Panel(
                      borderColor: cDanger,
                      child: Text('Gagal memuat data: ${appState.error}', style: const TextStyle(color: cDanger)),
                    ),
                  if (ps.isEmpty)
                    Panel(
                      padding: const EdgeInsets.all(28),
                      child: Column(children: [
                        Icon(Icons.add_location_alt_outlined, size: 52, color: cMuted),
                        const SizedBox(height: 12),
                        const Text('Jurnalmu masih kosong',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Tandai tempat pertamamu dengan foto dan lokasi GPS.',
                            textAlign: TextAlign.center, style: TextStyle(color: cMuted)),
                        const SizedBox(height: 18),
                        FilledButton(
                          style: tealStyle(),
                          onPressed: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => const AddPlaceScreen())),
                          child: const Text('Tambah Tempat Pertama'),
                        ),
                      ]),
                    )
                  else
                    for (final p in ps) JournalCard(p),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class JournalCard extends StatelessWidget {
  final Place p;
  const JournalCard(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p))),
        child: Container(
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              PlacePhoto(p, height: 190),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, cBg.withAlpha(235)],
                      stops: const [0.4, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Pill(p.category.name,
                    color: p.category.group.color, icon: p.category.icon, bg: Colors.black.withAlpha(150)),
              ),
              Positioned(top: 12, right: 12, child: VerifiedBadge(p.verified, onDark: true)),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  Text('${timeAgo(p.date)} · ${fmtDate(p.date)} ${fmtTime(p.date)}',
                      style: TextStyle(fontSize: 12.5, color: cMuted)),
                ]),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(Icons.location_on, size: 16, color: cTealLight),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(coordText(p.pos.latitude, p.pos.longitude),
                      style: TextStyle(fontSize: 12.5, color: cMuted)),
                ),
                Icon(Icons.chevron_right, color: cMuted),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              const BrandBar('Beranda'),
              Row(children: [
                Expanded(
                  child: TabBar(
                    labelColor: cTeal,
                    indicatorColor: cTeal,
                    tabs: [Tab(child: Text('Untuk Kamu')), Tab(child: Text('Mengikuti')), Tab(child: Text('Jurnal'))],
                  ),
                ),
                IconButton(
                  tooltip: 'Postingan baru',
                  icon: Icon(Icons.add_box_outlined, color: cTeal),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewPostScreen())),
                ),
              ]),
              const Expanded(child: TabBarView(children: [FeedList(false), FeedList(true), JournalView()])),
            ]),
          ),
        ),
      );
}
