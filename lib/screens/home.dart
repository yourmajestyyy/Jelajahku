import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<Place>> _feed = Repo.feed();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none))],
      ),
      body: StreamBuilder<List<Place>>(
        stream: _feed,
        builder: (context, snap) {
          final items = snap.data ?? const <Place>[];
          return ListView(padding: const EdgeInsets.only(bottom: 100), children: [
            const _Summary(),
            if (snap.hasError)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal memuat feed: ${snap.error}', style: const TextStyle(color: Colors.red)),
              )
            else if (!snap.hasData)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator(color: kOrange)),
              )
            else if (items.isEmpty)
              const _Empty()
            else
              for (final p in items) PlaceCard(key: ValueKey(p.id), place: p),
          ]);
        },
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(48),
        child: Column(children: [
          Icon(Icons.add_a_photo_outlined, size: 56, color: Colors.black26),
          SizedBox(height: 12),
          Text('Belum ada tempat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
          SizedBox(height: 4),
          Text('Ketuk tombol kamera di tengah untuk submit tempat pertamamu.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
        ]),
      );
}

class _Summary extends StatelessWidget {
  const _Summary();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (_, __) {
        final top = appState.topCategory;
        return Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Halo, ${appState.userName}!',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(height: 4),
            Text(top == null ? 'Submit tempat pertamamu hari ini' : 'Kamu lagi jadi ${top.type}',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 16),
            Row(children: [
              Stat('Tempat', '${appState.mine.length}'),
              Stat('Poin', '${appState.points}'),
              Stat('Achievement', '${appState.unlocked}/${achievements.length}'),
            ]),
          ]),
        );
      },
    );
  }
}

class PlaceCard extends StatefulWidget {
  final Place place;
  const PlaceCard({super.key, required this.place});

  @override
  State<PlaceCard> createState() => _PlaceCardState();
}

class _PlaceCardState extends State<PlaceCard> {
  bool kudos = false;
  int page = 0;

  Widget _photo(Place p) => p.photo != null
      ? Image.memory(p.photo!, fit: BoxFit.cover, width: double.infinity, gaplessPlayback: true)
      : Container(color: Colors.black12, child: const Center(child: Icon(Icons.image_not_supported_outlined, size: 40, color: Colors.black38)));

  @override
  Widget build(BuildContext context) {
    final p = widget.place;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: Colors.white,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            CircleAvatar(
              backgroundColor: kOrange,
              child: Text(initial(p.userName), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.userName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${fmtDate(p.date)} · ${two(p.date.hour)}:${two(p.date.minute)}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ]),
            ),
            VerifiedBadge(p.verified),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Icon(p.category.icon, color: p.category.color, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
            ),
          ]),
        ),
        if (p.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text(p.note, style: const TextStyle(color: Colors.black87)),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Stat('Kategori', p.category.name),
            Stat('Tipe', p.category.type),
            Stat('Akurasi GPS', p.accuracy > 0 ? '±${p.accuracy.round()} m' : '-'),
          ]),
        ),
        SizedBox(
          height: 280,
          child: Stack(children: [
            PageView(
              onPageChanged: (i) => setState(() => page = i),
              children: [_photo(p), MiniMap(p)],
            ),
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 2; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: page == i ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: page == i ? kOrange : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [BoxShadow(blurRadius: 2, color: Colors.black26)],
                    ),
                  ),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(children: [
            IconButton(
              onPressed: () => setState(() => kudos = !kudos),
              icon: Icon(kudos ? Icons.thumb_up : Icons.thumb_up_outlined, color: kudos ? kOrange : Colors.black54),
            ),
            IconButton(onPressed: () {}, icon: const Icon(Icons.chat_bubble_outline, color: Colors.black54)),
            const Spacer(),
            IconButton(onPressed: () {}, icon: const Icon(Icons.ios_share, color: Colors.black54)),
          ]),
        ),
      ]),
    );
  }
}
