import 'package:flutter/material.dart' hide Text;
import 'tr.dart';
import 'package:flutter_map/flutter_map.dart';
import 'data.dart';
import 'theme.dart';

// Server CARTO sekarang minta API key, jadi pakai OpenStreetMap lalu digelapkan lewat filter warna.
const _invert = ColorFilter.matrix(<double>[
  -0.9, 0, 0, 0, 255, //
  0, -0.9, 0, 0, 255,
  0, 0, -0.9, 0, 255,
  0, 0, 0, 1, 0,
]);

TileLayer darkTiles() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.jelajahku',
      tileBuilder: (context, tile, _) => isDark.value ? ColorFiltered(colorFilter: _invert, child: tile) : tile,
    );

TileLayer osmTiles() => darkTiles();

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
String two(int n) => n.toString().padLeft(2, '0');
String fmtDate(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';
String fmtTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
String initial(String s) => s.trim().isEmpty ? '?' : s.trim()[0].toUpperCase();

String coordText(double lat, double lng) =>
    '${lat.abs().toStringAsFixed(4)}° ${lat < 0 ? 'S' : 'N'}, ${lng.abs().toStringAsFixed(4)}° ${lng < 0 ? 'W' : 'E'}';

String timeAgo(DateTime d) {
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (days <= 0) return 'Hari ini';
  if (days == 1) return 'Kemarin';
  return '$days hari lalu';
}

Widget sectionTitle(IconData icon, String text, {String? trailing, Color? color}) => Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: Row(children: [
        Icon(icon, size: 20, color: color ?? cTealLight),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        if (trailing != null) Text(trailing, style: TextStyle(fontSize: 12.5, color: cMuted)),
      ]),
    );

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? cCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? cBorder),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: box);
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color? color;
  final IconData? icon;
  final Color? bg;
  const Pill(this.text, {super.key, this.color, this.icon, this.bg});

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? cTealLight;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg ?? color.withAlpha(36), borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
          Flexible(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
  }
}

class VerifiedBadge extends StatelessWidget {
  final bool verified;
  final bool onDark;
  const VerifiedBadge(this.verified, {super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) => Pill(
        verified ? 'Lokasi Terverifikasi' : 'Mode Uji',
        color: verified ? cGreen : cMuted,
        icon: verified ? Icons.verified : Icons.science_outlined,
        bg: onDark ? Colors.black.withAlpha(150) : null,
      );
}

class GradBar extends StatelessWidget {
  final double value;
  final Color? a, b;
  const GradBar(this.value, {super.key, this.a, this.b});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 8,
          color: cBorder,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0).toDouble(),
            child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [a ?? cTeal, b ?? cGreen]))),
          ),
        ),
      );
}

class Stat extends StatelessWidget {
  final String label, value;
  final Color color;
  const Stat(this.label, this.value, {super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: cMuted)),
          const SizedBox(height: 3),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        ]),
      );
}

class TierMedal extends StatelessWidget {
  final int tier, current;
  const TierMedal(this.tier, this.current, {super.key});

  @override
  Widget build(BuildContext context) {
    final done = tier <= current;
    final col = tierColors[tier];
    return Column(children: [
      Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? col.withAlpha(40) : cBg,
            border: Border.all(color: done ? col : cBorder, width: 1.5),
          ),
          child: Icon(done ? Icons.workspace_premium : Icons.lock_outline, size: 20, color: done ? col : cMuted),
        ),
        if (done)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: cGreen),
              child: const Icon(Icons.check, size: 11, color: Colors.black),
            ),
          ),
      ]),
      const SizedBox(height: 5),
      Text(tierNames[tier],
          style: TextStyle(fontSize: 10, fontWeight: done ? FontWeight.w700 : FontWeight.w500, color: done ? Colors.white : cMuted)),
    ]);
  }
}

class PinMarker extends StatelessWidget {
  final Place p;
  final bool selected;
  const PinMarker(this.p, {super.key, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final c = selected ? cTeal : p.category.group.color;
    final size = selected ? 44.0 : 34.0;
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: selected ? cTeal : cCard,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? Colors.white : c, width: 2),
          boxShadow: [BoxShadow(color: c.withAlpha(110), blurRadius: selected ? 16 : 8)],
        ),
        child: Icon(p.category.icon, size: selected ? 22 : 17, color: selected ? Colors.white : c),
      ),
    );
  }
}

class PlacePhoto extends StatelessWidget {
  final Place place;
  final double height;
  const PlacePhoto(this.place, {super.key, required this.height});

  @override
  Widget build(BuildContext context) => place.photo != null
      ? Image.memory(place.photo!, height: height, width: double.infinity, fit: BoxFit.cover, gaplessPlayback: true)
      : Container(
          height: height,
          width: double.infinity,
          color: cCard,
          child: Center(child: Icon(Icons.image_not_supported_outlined, color: cMuted)),
        );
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
          darkTiles(),
          MarkerLayer(markers: [
            Marker(point: place.pos, width: 52, height: 52, child: PinMarker(place, selected: true)),
          ]),
        ],
      );
}

class BrandBar extends StatelessWidget {
  final String title;
  const BrandBar(this.title, {super.key});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: appState,
        builder: (_, __) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cBorder),
              ),
              child: Icon(Icons.explore, color: cTealLight, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('JELAJAHKU',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: cTealLight)),
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ]),
            ),
            Pill('${appState.streak} Hari', color: cOrange, icon: Icons.local_fire_department),
            const SizedBox(width: 10),
            CircleAvatar(
              radius: 19,
              backgroundColor: cTeal,
              child: Text(initial(appState.userName),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      );
}

/// Kartu level & XP. Panggil TANPA `const` di dalam AnimatedBuilder.
class LevelCard extends StatelessWidget {
  const LevelCard({super.key});

  @override
  Widget build(BuildContext context) {
    final xpIn = appState.xpInLevel;
    const per = AppState.xpPerLevel;
    return Panel(
      child: Column(children: [
        Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: cTeal.withAlpha(50),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cTeal.withAlpha(120)),
            ),
            child: Icon(Icons.explore, size: 30, color: cTealLight),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Level ${appState.level}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(appState.levelTitle,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cTealLight)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('Lencana', style: TextStyle(fontSize: 11, color: cMuted)),
            Text('${appState.badgeCount} Terbuka',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: cOrange)),
          ]),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Text('Kemajuan Ekspedisi', style: TextStyle(fontSize: 12, color: cMuted)),
          const Spacer(),
          Text('$xpIn / $per XP', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
        GradBar(xpIn / per),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('${per - xpIn} XP lagi menuju Level ${appState.level + 1}',
              style: TextStyle(fontSize: 12, color: cMuted)),
        ),
      ]),
    );
  }
}
