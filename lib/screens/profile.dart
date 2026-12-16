import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.settings_outlined))],
      ),
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final top = appState.topCategory;
          final maxN = categories.map(appState.countIn).fold<int>(1, (a, b) => b > a ? b : a);
          return ListView(padding: const EdgeInsets.only(bottom: 100), children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: kOrange,
                  child: Text(appState.userName[0],
                      style: const TextStyle(fontSize: 36, color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 12),
                Text(appState.userName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 8),
                Chip(
                  avatar: Icon(top?.icon ?? Icons.explore, size: 18, color: top?.color ?? Colors.black54),
                  label: Text(top == null ? 'Belum punya tipe' : 'Tipe: ${top.type}'),
                  backgroundColor: kBg,
                  side: BorderSide.none,
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Stat('Tempat', '${appState.places.length}'),
                  Stat('Poin', '${appState.points}'),
                  Stat('Achievement', '${appState.unlocked}/${achievements.length}'),
                ]),
              ]),
            ),
            Container(
              margin: const EdgeInsets.only(top: 8),
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Sebaran kategori', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Icon(c.icon, size: 20, color: c.color),
                      const SizedBox(width: 8),
                      SizedBox(width: 64, child: Text(c.name)),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: appState.countIn(c) / maxN,
                          minHeight: 8,
                          color: c.color,
                          backgroundColor: Colors.black12,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${appState.countIn(c)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
