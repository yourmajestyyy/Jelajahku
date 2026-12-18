import 'dart:async';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, compute, defaultTargetPlatform, kDebugMode;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import 'achievement_detail.dart';
import 'category_sheet.dart';

/// Dijalankan di isolate: perkecil foto lalu bakar watermark ke piksel.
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
  PlaceCategory? _cat;
  Uint8List? _raw;
  Position? _pos;
  DateTime? _shotAt;
  bool _verified = false, _busy = false, _saving = false;

  bool get _mobile =>
      defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    _note.addListener(() => setState(() {}));
  }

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
      final bytes = await shot.readAsBytes();
      if (!mounted) return;
      setState(() {
        _raw = bytes;
        _pos = pos;
        _shotAt = DateTime.now();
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

  Place _draft(PlaceCategory cat, Position pos, DateTime at, Uint8List? photo) => Place(
        id: '',
        uid: appState.user?.uid ?? '',
        userName: appState.userName,
        name: _name.text.trim(),
        note: _note.text.trim(),
        category: cat,
        pos: LatLng(pos.latitude, pos.longitude),
        date: at,
        photo: photo,
        accuracy: pos.accuracy,
        verified: _verified,
      );

  bool get _ready =>
      _raw != null && _pos != null && _cat != null && _name.text.trim().isNotEmpty && !_busy && !_saving;

  Future<void> _save() async {
    final cat = _cat, pos = _pos, raw = _raw, at = _shotAt;
    if (cat == null || pos == null || raw == null || at == null || _name.text.trim().isEmpty) return;
    final uid = appState.user?.uid;
    if (uid == null) {
      _toast('Sesi habis, silakan masuk lagi');
      return;
    }
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final name = _name.text.trim();
      String clean(String s) => s.replaceAll(RegExp(r'[^\x20-\x7E]'), '');
      final lines = [
        'Jelajahku | ${clean(appState.userName)}',
        '${clean(name)} | ${clean(cat.name)}',
        '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} (+-${pos.accuracy.round()} m)',
        '${fmtDate(at)} ${fmtTime(at)}',
      ];
      final stamped = await compute(_stampJpg, {'bytes': raw, 'lines': lines});
      final unlocks = appState.unlockedBy(_draft(cat, pos, at, stamped));
      await Repo.add(
        uid: uid,
        userName: appState.userName,
        name: name,
        note: _note.text.trim(),
        category: cat.name,
        lat: pos.latitude,
        lng: pos.longitude,
        accuracy: pos.accuracy,
        verified: _verified,
        photo: stamped,
      ).timeout(const Duration(seconds: 20));
      if (unlocks.isNotEmpty) {
        nav.pushReplacement(MaterialPageRoute(builder: (_) => AchievementUnlockedScreen(unlocks.first)));
      } else {
        nav.pop();
        messenger.showSnackBar(const SnackBar(content: Text('Tersimpan! +50 XP')));
      }
    } on FirebaseException catch (e) {
      _toast('Gagal menyimpan: ${e.message ?? e.code}');
    } catch (e) {
      _toast('Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _label(String t) => Text(t,
      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: cMuted));

  Widget _photoCard() {
    if (_raw == null) {
      return GestureDetector(
        onTap: _busy ? null : _capture,
        child: Container(
          height: 230,
          width: double.infinity,
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cTeal.withAlpha(150), width: 1.5),
          ),
          child: Center(
            child: _busy
                ? const CircularProgressIndicator(color: cTealLight)
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: cTeal.withAlpha(45)),
                      child: const Icon(Icons.photo_camera, size: 30, color: cTealLight),
                    ),
                    const SizedBox(height: 12),
                    const Text('Ambil Foto di Lokasi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 28),
                      child: Text(
                        'Kamera langsung dengan GPS aktif. Lokasi tercatat otomatis dan tidak bisa diubah.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: cMuted),
                      ),
                    ),
                  ]),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(children: [
        Image.memory(_raw!, height: 250, width: double.infinity, fit: BoxFit.cover),
        Positioned(
          top: 12,
          left: 12,
          child: Pill('Foto Utama', icon: Icons.star_outline, bg: Colors.black.withAlpha(150)),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: FilledButton.icon(
            onPressed: _busy || _saving ? null : _capture,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.black.withAlpha(170),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
            ),
            icon: const Icon(Icons.photo_camera, size: 18),
            label: const Text('Ganti Foto'),
          ),
        ),
      ]),
    );
  }

  Widget _nameCard() => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _label('NAMA TEMPAT'),
            const Spacer(),
            if (_raw != null) VerifiedBadge(_verified),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: inset('Contoh: Gunung Bromo', icon: _cat?.icon ?? Icons.place_outlined),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cBorder),
            ),
            child: Row(children: [
              Icon(_pos == null ? Icons.gps_not_fixed : Icons.near_me, size: 20, color: cTealLight),
              const SizedBox(width: 10),
              Expanded(
                child: _pos == null
                    ? const Text('Lokasi terisi otomatis dari GPS saat kamu mengambil foto.',
                        style: TextStyle(fontSize: 12.5, color: cMuted))
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(coordText(_pos!.latitude, _pos!.longitude),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('Terdeteksi via GPS ±${_pos!.accuracy.round()} m',
                            style: const TextStyle(fontSize: 12, color: cMuted)),
                      ]),
              ),
            ]),
          ),
        ]),
      );

  Widget _catCard() {
    final quick = <PlaceCategory>[
      for (final n in ['Gunung', 'Pantai', 'Kafe', 'Danau', 'Museum']) catByName(n),
    ];
    if (_cat != null && !quick.contains(_cat)) quick.insert(0, _cat!);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('PILIH KATEGORI'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in quick)
            GestureDetector(
              onTap: () => setState(() => _cat = c),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: _cat == c ? cTeal : cBg,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: _cat == c ? cTealLight : cBorder),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(c.icon, size: 16, color: _cat == c ? Colors.white : cMuted),
                  const SizedBox(width: 6),
                  Text(c.name,
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700, color: _cat == c ? Colors.white : cMuted)),
                ]),
              ),
            ),
          GestureDetector(
            onTap: () async {
              final c = await showCategorySheet(context, _cat);
              if (c != null) setState(() => _cat = c);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: cTealLight.withAlpha(150)),
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.grid_view, size: 16, color: cTealLight),
                SizedBox(width: 6),
                Text('Semua Kategori',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cTealLight)),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _noteCard() => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _label('CATATAN PENGALAMAN'),
            const Spacer(),
            Text('${_note.text.length} / 300 karakter',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cGreen)),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            maxLines: 4,
            maxLength: 300,
            decoration: inset('Ceritakan pengalamanmu di sini...').copyWith(counterText: ''),
          ),
        ]),
      );

  Widget _dateCard() {
    final d = _shotAt ?? DateTime.now();
    return Panel(
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: cBg, borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.calendar_today, size: 20, color: cTealLight),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Tanggal Kunjungan', style: TextStyle(fontSize: 12, color: cMuted)),
            Text('${fmtDate(d)}, ${fmtTime(d)}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
        const Pill('Otomatis', color: cMuted),
      ]),
    );
  }

  Widget _unlockCard() {
    final cat = _cat, pos = _pos, at = _shotAt;
    if (_raw == null || cat == null || pos == null || at == null) return const SizedBox.shrink();
    final un = appState.unlockedBy(_draft(cat, pos, at, null));
    var xp = 50;
    for (final u in un) {
      xp += tierXp[u.tier];
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cOrange.withAlpha(28),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cOrange.withAlpha(120)),
        ),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: cOrange.withAlpha(60), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.workspace_premium, color: cOrange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(un.isEmpty ? 'HADIAH TEMPAT BARU' : 'SIAP TERBUKA!',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: cOrange)),
                const SizedBox(width: 8),
                Pill('+$xp XP', color: cOrange),
              ]),
              const SizedBox(height: 4),
              Text(
                  un.isEmpty
                      ? 'Menambah progres achievement-mu'
                      : 'Pencapaian ${un.first.a.title} Tier ${tierNames[un.first.tier]}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const Text('Tersimpan segera setelah tempat dikirim',
                  style: TextStyle(fontSize: 12, color: cMuted)),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final missing = <String>[
      if (_raw == null) 'foto',
      if (_name.text.trim().isEmpty) 'nama tempat',
      if (_cat == null) 'kategori',
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Tempat'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        _photoCard(),
        const SizedBox(height: 12),
        _nameCard(),
        const SizedBox(height: 12),
        _catCard(),
        const SizedBox(height: 12),
        _noteCard(),
        const SizedBox(height: 12),
        _dateCard(),
        _unlockCard(),
        const SizedBox(height: 18),
        FilledButton.icon(
          style: tealStyle(),
          onPressed: _ready ? _save : null,
          icon: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : const Icon(Icons.check_circle_outline, size: 20),
          label: Text(_saving ? 'Menyimpan...' : 'Simpan Tempat'),
        ),
        const SizedBox(height: 10),
        Text(
          missing.isEmpty
              ? 'Watermark koordinat ditambahkan ke fotomu saat disimpan.'
              : 'Lengkapi dulu: ${missing.join(', ')}.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: cMuted),
        ),
      ]),
    );
  }
}
