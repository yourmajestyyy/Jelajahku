import 'package:flutter/material.dart' hide Text;
import '../nav.dart';
import '../social.dart';
import '../theme.dart';
import '../tr.dart';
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
  // Urutan halaman (indeks dipakai juga oleh shellTab): 0 Peta, 1 Jelajah, 2 Beranda, 3 Profil.
  int _i = 2;
  static const _pages = [
    MapScreen(),
    ExploreScreen(),
    HomeScreen(),
    ProfileScreen()
  ];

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

  void _select(int idx) => setState(() {
        _i = idx;
        shellTab.value = idx;
      });

  void _add() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const AddPlaceScreen()));

  Widget _item(int idx, IconData off, IconData on, String label) {
    final sel = _i == idx;
    return Expanded(
      child: InkWell(
        onTap: () => _select(idx),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(sel ? on : off, size: 22, color: sel ? cBrandOrange : cMuted),
            const SizedBox(height: 3),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: bodyFont(
                    size: 12,
                    weight: FontWeight.w600,
                    color: sel ? cText : cMuted,
                    lineHeight: 14,
                    letterSpacing: 0.3)),
          ]),
        ),
      ),
    );
  }

  Widget _nav() {
    // Tinggi total 80: 16 untuk tombol Tambah yang menonjol + 64 untuk bar.
    return Container(
      color: cBg,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 80,
          child: Stack(children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 64,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                decoration: BoxDecoration(
                    color: cSurface,
                    border: Border(top: BorderSide(color: cBorder))),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _item(2, Icons.home_outlined, Icons.home, 'Beranda'),
                      _item(
                          1, Icons.explore_outlined, Icons.explore, 'Jelajah'),
                      Expanded(
                        child: InkWell(
                          onTap: _add,
                          child: SizedBox(
                            height: 47,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('Tambah',
                                    style: bodyFont(
                                        size: 12,
                                        weight: FontWeight.w600,
                                        color: cText,
                                        lineHeight: 14,
                                        letterSpacing: 0.3)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      _item(0, Icons.map_outlined, Icons.map, 'Peta'),
                      _item(3, Icons.person_outline, Icons.person, 'Profil'),
                    ]),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _add,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cBrandOrange,
                      shape: BoxShape.circle,
                      border: Border.all(color: cBg, width: 4),
                    ),
                    child: const Icon(Icons.add, size: 26, color: Colors.white),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _i, children: _pages),
      bottomNavigationBar: _nav(),
    );
  }
}
