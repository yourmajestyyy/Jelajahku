import 'dart:async';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, compute, defaultTargetPlatform, kDebugMode;
import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

/// Dijalankan di isolate (compute): perkecil foto lalu bakar watermark ke piksel.
Uint8List _stampJpg(Map<String, dynamic> a) {
  var im = img.decodeImage(a['bytes'] as Uint8List)!;
  im = img.bakeOrientation(im);
  if (im.width > 800) im = img.copyResize(im, width: 800);
  final lines = (a['lines'] as List).cast<String>();
  final h = lines.length * 26 + 16;
  img.fillRect(im,
      x1: 0, y1: im.height - h, x2: im.width, y2: im.height, color: img.ColorRgba8(0, 0, 0, 160));
  var y = im.height - h + 8;
  for (final l in lines) {
    img.drawString(im, l, font: img.arial24, x: 14, y: y, color: img.ColorRgb8(255, 255, 255));
    y += 26;
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 72));
}

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _name = TextEditingController();
  final _note = TextEditingController();
  Category _cat = categories.first;
  Uint8List? _photo;
  Position? _pos;
  bool _verified = false;
  bool _busy = false;

  bool get _mobile =>
      defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _ensureLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      try {
        await Geolocator.openLocationSettings();
      } catch (_) {}
      throw 'Aktifkan lokasi (GPS) dulu, lalu coba lagi.';
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      throw 'Izin lokasi ditolak. Aktifkan di pengaturan aplikasi.';
    }
  }

  Future<void> _capture() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _toast('Isi nama tempat dulu ya');
      return;
    }
    setState(() => _busy = true);
    try {
      if (!_mobile && !kDebugMode) throw 'Foto tempat hanya bisa lewat HP (kamera + GPS).';
      await _ensureLocation();
      final shot = await ImagePicker().pickImage(
        source: _mobile ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (shot == null) return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
      if (pos.isMocked) throw 'Terdeteksi lokasi palsu (mock location). Matikan dulu ya.';
      if (pos.accuracy > 150) {
        throw 'Sinyal GPS kurang akurat (±${pos.accuracy.round()} m). Coba di tempat terbuka.';
      }
      final now = DateTime.now();
      String clean(String s) => s.replaceAll(RegExp(r'[^\x20-\x7E]'), '');
      final lines = [
        'Jelajahku | ${clean(appState.userName)}',
        '${clean(name)} | ${_cat.name}',
        '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} (+-${pos.accuracy.round()} m)',
        '${fmtDate(now)} ${two(now.hour)}:${two(now.minute)}',
      ];
      final bytes = await compute(_stampJpg, {'bytes': await shot.readAsBytes(), 'lines': lines});
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _pos = pos;
        _verified = _mobile;
      });
    } on TimeoutException {
      _toast('GPS belum dapat sinyal, coba lagi di tempat terbuka.');
    } catch (e) {
      _toast(e is String ? e : 'Gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_photo == null || _pos == null) {
      _toast('Ambil foto di lokasi dulu ya');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final uid = appState.user?.uid;
    if (uid == null) {
      _toast('Sesi habis, silakan masuk lagi');
      return;
    }
    setState(() => _busy = true);
    try {
      final draft = Place(
        id: '',
        uid: uid,
        userName: appState.userName,
        name: _name.text.trim(),
        note: _note.text.trim(),
        category: _cat,
        pos: LatLng(_pos!.latitude, _pos!.longitude),
        date: DateTime.now(),
        photo: _photo,
        accuracy: _pos!.accuracy,
        verified: _verified,
      );
      final unlocked = appState.unlockedBy(draft);
      await Repo.add(
        uid: uid,
        userName: draft.userName,
        name: draft.name,
        note: draft.note,
        category: _cat.name,
        lat: _pos!.latitude,
        lng: _pos!.longitude,
        accuracy: _pos!.accuracy,
        verified: _verified,
        photo: _photo!,
      ).timeout(const Duration(seconds: 20));
      nav.pop();
      final extra = unlocked.isEmpty ? '' : '\nAchievement baru: ${unlocked.join(', ')}';
      messenger.showSnackBar(SnackBar(content: Text('Tersimpan! +10 poin$extra')));
    } on FirebaseException catch (e) {
      _toast('Gagal menyimpan: ${e.message ?? e.code}');
    } catch (e) {
      _toast('Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kOrange, width: 1.5),
        ),
      );

  Widget _h(String n, String t) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Row(children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: kOrange,
            child: Text(n, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 8),
          Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final locked = _photo != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Tempat'), leading: const CloseButton()),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _h('1', 'Detail tempat'),
        TextField(controller: _name, enabled: !locked, decoration: _dec('Nama tempat')),
        const SizedBox(height: 14),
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
              onSelected: locked ? null : (_) => setState(() => _cat = c),
            ),
        ]),
        const SizedBox(height: 14),
        TextField(controller: _note, maxLines: 3, decoration: _dec('Catatan (opsional)')),
        const SizedBox(height: 16),
        _h('2', 'Foto di lokasi'),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: kOrange.withAlpha(24), borderRadius: BorderRadius.circular(12)),
          child: const Row(children: [
            Icon(Icons.shield_outlined, color: kOrange),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'GPS harus aktif. Lokasi diambil otomatis saat foto dan watermark dibakar ke foto, jadi tidak bisa diubah atau dipalsukan.',
                style: TextStyle(fontSize: 12.5),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        if (_photo == null)
          InkWell(
            onTap: _busy ? null : _capture,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 190,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kOrange, width: 1.5),
              ),
              child: Center(
                child: _busy
                    ? const CircularProgressIndicator(color: kOrange)
                    : const Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.photo_camera, size: 44, color: kOrange),
                        SizedBox(height: 8),
                        Text('Ambil foto di lokasi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        SizedBox(height: 2),
                        Text('Kamera langsung, tanpa galeri', style: TextStyle(color: Colors.black54, fontSize: 12)),
                      ]),
              ),
            ),
          )
        else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(_photo!, width: double.infinity, fit: BoxFit.cover),
          ),
          const SizedBox(height: 8),
          Row(children: [
            VerifiedBadge(_verified),
            const Spacer(),
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _photo = null;
                        _pos = null;
                      }),
              icon: const Icon(Icons.refresh),
              label: const Text('Ulangi foto'),
            ),
          ]),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: (_photo != null && !_busy) ? _save : null,
          style: FilledButton.styleFrom(
            backgroundColor: kOrange,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: _busy && _photo != null
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : const Text('Simpan tempat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}
