import 'package:flutter/material.dart';
import '../theme.dart';
import 'home.dart';
import 'map_screen.dart';
import 'add_place.dart';
import 'feed.dart';
import '../social.dart';
import 'profile.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;
  static const _pages = [HomeScreen(), FeedScreen(), MapScreen(), ProfileScreen()];

  @override
  void initState() {
    super.initState();
    Social.ensureProfile();
  }

  Widget _nav(int idx, IconData icon, String label) {
    final on = _i == idx;
    final color = on ? kOrange : Colors.black45;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _i = idx),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color),
          Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _i, children: _pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: kOrange,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(fullscreenDialog: true, builder: (_) => const AddPlaceScreen()),
        ),
        child: const Icon(Icons.add_a_photo, size: 26),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        padding: EdgeInsets.zero,
        height: 64,
        child: Row(children: [
          _nav(0, Icons.home_filled, 'Beranda'),
          _nav(1, Icons.explore_outlined, 'Jelajah'),
          const SizedBox(width: 64),
          _nav(2, Icons.map_outlined, 'Peta'),
          _nav(3, Icons.person_outline, 'Profil'),
        ]),
      ),
    );
  }
}
