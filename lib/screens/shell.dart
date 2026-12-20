import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../nav.dart';
import '../social.dart';
import '../theme.dart';
import 'beranda.dart';
import 'jelajah.dart';
import 'peta.dart';
import 'profil.dart';
import 'tambah.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 2;
  static const _pages = [MapScreen(), ExploreScreen(), HomeScreen(), ProfileScreen()];

  @override
  void initState() {
    super.initState();
    Social.ensureProfile();
    shellTab.value = _i;
    shellTab.addListener(_onShellTab);
  }

  void _onShellTab() {
    if (mounted && shellTab.value != _i) setState(() => _i = shellTab.value);
  }

  @override
  void dispose() {
    shellTab.removeListener(_onShellTab);
    super.dispose();
  }

  Widget _nav(int idx, IconData off, IconData on, String label) {
    final sel = _i == idx;
    final color = sel ? cTealLight : cMuted;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _i = idx;
          shellTab.value = idx;
        }),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(sel ? on : off, color: color),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _i, children: _pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: cTeal.withAlpha(110), blurRadius: 22)],
        ),
        child: FloatingActionButton(
          elevation: 0,
          backgroundColor: cTeal,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlaceScreen())),
          child: const Icon(Icons.add_location_alt, size: 28),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: cCard,
        surfaceTintColor: Colors.transparent,
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        padding: EdgeInsets.zero,
        height: 68,
        child: Row(children: [
          _nav(0, Icons.map_outlined, Icons.map, 'Peta'),
          _nav(1, Icons.explore_outlined, Icons.explore, 'Jelajah'),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('Tambah', style: TextStyle(fontSize: 11, color: cTealLight, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
          _nav(2, Icons.menu_book_outlined, Icons.menu_book, 'Beranda'),
          _nav(3, Icons.workspace_premium_outlined, Icons.workspace_premium, 'Profil'),
        ]),
      ),
    );
  }
}
