import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  String? filter;

  Widget _chip(String label, String? value) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: filter == value,
          showCheckmark: false,
          backgroundColor: Colors.white,
          selectedColor: kOrange,
          labelStyle: TextStyle(color: filter == value ? Colors.white : kInk, fontWeight: FontWeight.w600),
          onSelected: (_) => setState(() => filter = value),
        ),
      );

  void _detail(Place p) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            SizedBox(width: 40, height: 40, child: Pin(p.category)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
            ),
          ]),
          const SizedBox(height: 8),
          Text('${p.category.name} · ${fmtDate(p.date)}', style: const TextStyle(color: Colors.black54)),
          if (p.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(p.note),
          ],
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peta Saya')),
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final ps = appState.places.where((p) => filter == null || p.category.name == filter).toList();
          final options = ps.isEmpty
              ? MapOptions(initialCenter: const LatLng(-2.5, 118), initialZoom: 4)
              : MapOptions(
                  initialCameraFit: CameraFit.bounds(
                    bounds: LatLngBounds.fromPoints(ps.map((p) => p.pos).toList()),
                    padding: const EdgeInsets.all(70),
                    maxZoom: 9,
                  ),
                );
          return Stack(children: [
            FlutterMap(
              key: ValueKey('$filter-${ps.length}'),
              options: options,
              children: [
                osmTiles(),
                MarkerLayer(markers: [
                  for (final p in ps)
                    Marker(
                      point: p.pos,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(onTap: () => _detail(p), child: Pin(p.category)),
                    ),
                ]),
              ],
            ),
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _chip('Semua', null),
                    for (final c in categories) _chip(c.name, c.name),
                  ],
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
