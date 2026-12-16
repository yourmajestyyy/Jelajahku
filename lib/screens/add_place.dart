import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _name = TextEditingController();
  final _note = TextEditingController();
  Category _cat = categories.first;
  LatLng? _picked;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  void _save() {
    final messenger = ScaffoldMessenger.of(context);
    if (_name.text.trim().isEmpty || _picked == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Isi nama tempat dan pilih lokasi di peta dulu ya')));
      return;
    }
    final unlocked = appState.add(Place(_name.text.trim(), _cat, _picked!, DateTime.now(), _note.text.trim()));
    Navigator.pop(context);
    final extra = unlocked.isEmpty ? '' : '\nAchievement baru: ${unlocked.join(', ')}';
    messenger.showSnackBar(SnackBar(content: Text('+10 poin$extra')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Tempat'), leading: const CloseButton()),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: _name, decoration: _dec('Nama tempat')),
        const SizedBox(height: 16),
        const Text('Kategori', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in categories)
            ChoiceChip(
              avatar: Icon(c.icon, size: 18, color: _cat == c ? Colors.white : c.color),
              label: Text(c.name),
              selected: _cat == c,
              showCheckmark: false,
              backgroundColor: Colors.white,
              selectedColor: c.color,
              labelStyle: TextStyle(color: _cat == c ? Colors.white : kInk, fontWeight: FontWeight.w600),
              onSelected: (_) => setState(() => _cat = c),
            ),
        ]),
        const SizedBox(height: 16),
        TextField(controller: _note, maxLines: 3, decoration: _dec('Catatan (opsional)')),
        const SizedBox(height: 16),
        const Text('Lokasi (ketuk peta untuk memilih)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SizedBox(
          height: 280,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: FlutterMap(
              options: MapOptions(
                initialCenter: const LatLng(-2.5, 118),
                initialZoom: 4,
                onTap: (_, pt) => setState(() => _picked = pt),
              ),
              children: [
                osmTiles(),
                if (_picked != null)
                  MarkerLayer(markers: [
                    Marker(
                      point: _picked!,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: Icon(Icons.location_on, color: _cat.color, size: 44),
                    ),
                  ]),
              ],
            ),
          ),
        ),
        if (_picked != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${_picked!.latitude.toStringAsFixed(4)}, ${_picked!.longitude.toStringAsFixed(4)}',
              style: const TextStyle(color: Colors.black54),
            ),
          ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(backgroundColor: kOrange, minimumSize: const Size.fromHeight(52)),
          child: const Text('Simpan tempat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}
