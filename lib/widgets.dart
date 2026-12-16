import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'data.dart';
import 'theme.dart';

TileLayer osmTiles() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.jelajahku',
    );

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
String fmtDate(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';
String two(int n) => n.toString().padLeft(2, '0');
String initial(String s) => s.trim().isEmpty ? '?' : s.trim()[0].toUpperCase();

class Stat extends StatelessWidget {
  final String label, value;
  const Stat(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 2),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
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

class VerifiedBadge extends StatelessWidget {
  final bool verified;
  const VerifiedBadge(this.verified, {super.key});

  @override
  Widget build(BuildContext context) {
    final col = verified ? const Color(0xFF2E7D32) : Colors.black54;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: col.withAlpha(28), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(verified ? Icons.verified : Icons.science_outlined, size: 14, color: col),
        const SizedBox(width: 4),
        Text(verified ? 'Lokasi terverifikasi' : 'Mode uji',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: col)),
      ]),
    );
  }
}

class MiniMap extends StatelessWidget {
  final Place place;
  const MiniMap(this.place, {super.key});

  @override
  Widget build(BuildContext context) => FlutterMap(
        options: MapOptions(
          initialCenter: place.pos,
          initialZoom: 12,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          osmTiles(),
          MarkerLayer(markers: [
            Marker(
              point: place.pos,
              width: 40,
              height: 40,
              child: Pin(place.category),
            ),
          ]),
        ],
      );
}
