import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'data.dart';
import 'theme.dart';

TileLayer osmTiles() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.jelajahku',
    );

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
String fmtDate(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

class Stat extends StatelessWidget {
  final String label, value;
  const Stat(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
        ]),
      );
}

class Pin extends StatelessWidget {
  final Category c;
  const Pin(this.c, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: c.color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
        ),
        child: Icon(c.icon, color: Colors.white, size: 22),
      );
}

class MiniMap extends StatelessWidget {
  final Place place;
  const MiniMap(this.place, {super.key});

  @override
  Widget build(BuildContext context) => FlutterMap(
        options: MapOptions(
          initialCenter: place.pos,
          initialZoom: 8,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          osmTiles(),
          MarkerLayer(markers: [
            Marker(point: place.pos, width: 40, height: 40, child: Pin(place.category)),
          ]),
        ],
      );
}
