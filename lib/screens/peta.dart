import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_tempat.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mc = MapController();
  String? group, selId;
  bool _fitted = false;
  bool _mine = true; // true = Submit Saya, false = peta saja

  @override
  void initState() {
    super.initState();
    appState.addListener(_onData);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onData());
  }

  @override
  void dispose() {
    appState.removeListener(_onData);
    _mc.dispose();
    super.dispose();
  }

  List<Place> _filtered() =>
      appState.mine.where((p) => group == null || p.category.group.name == group).toList();

  void _onData() {
    if (!_fitted && mounted && appState.mine.isNotEmpty) {
      _fitted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit(_filtered()));
    }
  }

  void _fit(List<Place> ps) {
    if (ps.isEmpty || !mounted) return;
    try {
      _mc.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(ps.map((p) => p.pos).toList()),
        padding: const EdgeInsets.all(90),
        maxZoom: 12,
      ));
    } catch (_) {}
  }

  void _zoom(double d) {
    try {
      final c = _mc.camera;
      _mc.move(c.center, math.min(18.0, math.max(2.0, c.zoom + d)));
    } catch (_) {}
  }

  void _setGroup(String? g) {
    setState(() {
      group = g;
      selId = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _fit(_filtered()));
  }

  Widget _chip(String label, String? value) {
    final on = group == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => _setGroup(value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: on ? cTeal : cCard.withAlpha(230),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? cTeal : cBorder),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? Colors.white : cMuted)),
        ),
      ),
    );
  }

  Widget _ctl(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          margin: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            color: cCard.withAlpha(230),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cBorder),
          ),
          child: Icon(icon, color: cTealLight, size: 22),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final all = appState.mine;
          final ps = _mine ? _filtered() : <Place>[];
          Place? sel;
          for (final p in ps) {
            if (p.id == selId) sel = p;
          }
          sel ??= ps.isNotEmpty ? ps.first : null;

          return Stack(children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _mc,
                options: MapOptions(initialCenter: const LatLng(-2.5, 118), initialZoom: 4),
                children: [
                  darkTiles(),
                  MarkerLayer(markers: [
                    for (final p in ps)
                      Marker(
                        point: p.pos,
                        width: 56,
                        height: 56,
                        child: GestureDetector(
                          onTap: () {
                            setState(() => selId = p.id);
                            try {
                              _mc.move(p.pos, math.max(_mc.camera.zoom, 10.0));
                            } catch (_) {}
                          },
                          child: PinMarker(p, selected: p.id == sel?.id),
                        ),
                      ),
                  ]),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [cBg, cBg.withAlpha(0)],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Column(children: [
                    const BrandBar('Peta Saya'),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: true, label: Text('Submit Saya'), icon: Icon(Icons.bookmark_added)),
                          ButtonSegment(value: false, label: Text('Peta'), icon: Icon(Icons.map_outlined)),
                        ],
                        selected: {_mine},
                        showSelectedIcon: false,
                        onSelectionChanged: (v) => setState(() => _mine = v.first),
                      ),
                    ),
                    if (_mine) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Panel(
                        padding: const EdgeInsets.all(12),
                        color: cCard.withAlpha(235),
                        child: Row(children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: cBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.bookmark_added, size: 20, color: cTealLight),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${all.length} Tempat • ${appState.categoriesUsed} Kategori',
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('${appState.verifiedCount} terverifikasi GPS',
                                  style: const TextStyle(fontSize: 12, color: cGreen)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _chip('Semua (${all.length})', null),
                          for (final g in catGroups)
                            _chip('${g.short} (${all.where((p) => p.category.group == g).length})', g.name),
                        ],
                      ),
                    ),
                    ],
                    Padding(
                      padding: EdgeInsets.only(top: 4, left: 18),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('© OpenStreetMap contributors © CARTO',
                            style: TextStyle(fontSize: 9, color: cMuted)),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: sel != null ? 330 : 24,
              child: Column(children: [
                _ctl(Icons.my_location, () => _fit(ps)),
                _ctl(Icons.add, () => _zoom(1)),
                _ctl(Icons.remove, () => _zoom(-1)),
              ]),
            ),
            if (_mine && ps.isEmpty)
              Center(
                child: Panel(
                  padding: EdgeInsets.all(20),
                  child: Text('Belum ada tempat di sini.\nTandai lewat tombol tambah di tengah.',
                      textAlign: TextAlign.center, style: TextStyle(color: cMuted)),
                ),
              ),
            if (sel != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: _SelectedCard(sel),
              ),
          ]);
        },
      ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  final Place p;
  const _SelectedCard(this.p);

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: cCard.withAlpha(245),
      padding: const EdgeInsets.all(14),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Pill(p.category.name, color: p.category.group.color, icon: p.category.icon),
          const SizedBox(width: 8),
          VerifiedBadge(p.verified),
        ]),
        const SizedBox(height: 8),
        Text(p.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        Text(coordText(p.pos.latitude, p.pos.longitude),
            style: TextStyle(fontSize: 12.5, color: cMuted)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(children: [
            PlacePhoto(p, height: 120),
            Positioned(
              left: 8,
              bottom: 8,
              child: Pill('Dikunjungi ${timeAgo(p.date).toLowerCase()}',
                  color: Colors.white, icon: Icons.schedule, bg: Colors.black.withAlpha(150)),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: tealStyle(h: 48),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p))),
          icon: const Icon(Icons.arrow_forward, size: 18),
          label: const Text('Lihat Detail Tempat'),
        ),
      ]),
    );
  }
}
