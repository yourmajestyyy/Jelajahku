import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

Future<PlaceCategory?> showCategorySheet(BuildContext context, PlaceCategory? current) {
  return showModalBottomSheet<PlaceCategory>(
    context: context,
    isScrollControlled: true,
    backgroundColor: cBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _CategorySheet(current: current),
  );
}

class _CategorySheet extends StatefulWidget {
  final PlaceCategory? current;
  const _CategorySheet({required this.current});

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  PlaceCategory? sel;
  String q = '';

  @override
  void initState() {
    super.initState();
    sel = widget.current;
  }

  Widget _tile(PlaceCategory c) {
    final on = sel == c;
    return GestureDetector(
      onTap: () => setState(() => sel = c),
      child: Container(
        decoration: BoxDecoration(
          color: on ? cTeal : cCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: on ? cTealLight : cBorder),
          boxShadow: on ? [BoxShadow(color: cTeal.withAlpha(90), blurRadius: 14)] : null,
        ),
        padding: const EdgeInsets.all(6),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(c.icon, color: on ? Colors.white : cTealLight, size: 24),
          const SizedBox(height: 6),
          Text(c.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: on ? Colors.white : cMuted)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = <Widget>[];
    for (final g in catGroups) {
      final items = g.items.where((c) => c.name.toLowerCase().contains(q.toLowerCase())).toList();
      if (items.isEmpty) continue;
      groups.add(Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Row(children: [
          Icon(g.icon, size: 18, color: g.color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(g.name.toUpperCase(),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
          ),
          Text('${items.length} Pilihan', style: TextStyle(fontSize: 12, color: cMuted)),
        ]),
      ));
      groups.add(GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.95,
        children: [for (final c in items) _tile(c)],
      ));
    }

    return FractionallySizedBox(
      heightFactor: 0.92,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: cBorder, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('JELAJAHKU BARU',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: cTealLight)),
                Text('Pilih Kategori Tempat', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ]),
            ),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 10),
          TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: inset('Cari kategori tempat...', icon: Icons.search).copyWith(fillColor: cCard),
          ),
          Expanded(child: ListView(children: groups)),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: tealStyle(),
            onPressed: sel == null ? null : () => Navigator.pop(context, sel),
            icon: const Icon(Icons.check_circle_outline, size: 20),
            label: Text(sel == null ? 'Pilih Kategori' : 'Pilih Kategori ${sel!.name}'),
          ),
        ]),
      ),
    );
  }
}
