import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none))],
      ),
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) => ListView(
          padding: const EdgeInsets.only(bottom: 100),
          children: [
            const _Summary(),
            for (final p in appState.places) PlaceCard(place: p),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary();

  @override
  Widget build(BuildContext context) {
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
          Stat('Tempat', '${appState.places.length}'),
          Stat('Poin', '${appState.points}'),
          Stat('Achievement', '${appState.unlocked}/${achievements.length}'),
        ]),
      ]),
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
              child: Text(appState.userName[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(appState.userName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${fmtDate(p.date)} · ${p.category.name}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ]),
            ),
            Icon(p.category.icon, color: p.category.color),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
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
            const Stat('Poin', '+10'),
          ]),
        ),
        SizedBox(height: 170, child: MiniMap(p)),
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
