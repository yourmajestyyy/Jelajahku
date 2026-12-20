import 'dart:async';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, compute, defaultTargetPlatform, kDebugMode;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../repo.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart';
import 'achievement_detail.dart';
import 'category_sheet.dart';
import 'tambah_saved.dart';
import 'tambah_views.dart';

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

enum _Step { camera, watermark, form }

/// Alur tambah tempat: Kamera & GPS -> Watermark -> Catat Kunjungan -> Tersimpan.
class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _name = TextEditingController();
  final _note = TextEditingController();
  _Step _step = _Step.camera;
  PlaceCategory? _cat;
  Uint8List? _raw;
  Position? _pos;
  DateTime? _shotAt;
  bool _verified = false, _busy = false, _saving = false, _share = true;

  // GPS langsung untuk layar kamera
  Position? _live;
  String? _gpsMsg;
  StreamSubscription<Position>? _gpsSub;

  bool get _mobile =>
      defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    _note.addListener(() => setState(() {}));
    _startGps();
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ------------------------------------------------------------------ GPS
  Future<void> _startGps() async {
    await _gpsSub?.cancel();
    _gpsSub = null;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) setState(() => _gpsMsg = 'GPS belum aktif');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gpsMsg = 'Izin lokasi ditolak');
        return;
      }
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 0),
      ).listen(
        (p) {
          if (!mounted) return;
          setState(() {
            _live = p;
            _gpsMsg = null;
          });
        },
        onError: (_) {
          if (mounted) setState(() => _gpsMsg = 'Sinyal GPS bermasalah');
        },
      );
    } catch (_) {
      if (mounted) setState(() => _gpsMsg = 'GPS tidak tersedia');
    }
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

  // ---------------------------------------------------------------- kamera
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
        _step = _Step.watermark;
      });
    } on TimeoutException {
      _toast('GPS belum dapat sinyal, coba lagi di tempat terbuka.');
    } catch (e) {
      _toast(e is String ? e : 'Gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _retake() {
    if (_saving) return;
    setState(() {
      _raw = null;
      _pos = null;
      _shotAt = null;
      _verified = false;
      _step = _Step.camera;
    });
  }

  void _goBack() {
    if (_saving) return;
    if (_step == _Step.form) {
      setState(() => _step = _Step.watermark);
    } else if (_step == _Step.watermark) {
      _retake();
    }
  }

  // ---------------------------------------------------------------- simpan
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

  /// XP yang akan didapat: 50 dasar + bonus achievement yang terbuka.
  int get _potentialXp {
    var xp = 50;
    final cat = _cat, pos = _pos, at = _shotAt;
    if (cat != null && pos != null && at != null) {
      for (final u in appState.unlockedBy(_draft(cat, pos, at, null))) {
        xp += tierXp[u.tier];
      }
    }
    return xp;
  }

  Future<void> _save() async {
    final cat = _cat, pos = _pos, raw = _raw, at = _shotAt;
    if (cat == null || pos == null || raw == null || at == null || _name.text.trim().isEmpty) return;
    final uid = appState.user?.uid;
    if (uid == null) {
      _toast('Sesi habis, silakan masuk lagi');
      return;
    }
    final nav = Navigator.of(context);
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
      final xp = _potentialXp;
      final shared = _share;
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
        shared: shared,
      ).timeout(const Duration(seconds: 20));
      nav.pushReplacement(MaterialPageRoute(
        builder: (_) => VisitSavedScreen(placeName: name, xpGained: xp, shared: shared),
      ));
      if (unlocks.isNotEmpty) {
        // Perayaan achievement tampil di atas layar "Kunjungan Tersimpan".
        Future.delayed(const Duration(milliseconds: 400), () {
          if (nav.mounted) {
            nav.push(MaterialPageRoute(builder: (_) => AchievementUnlockedScreen(unlocks.first)));
          }
        });
      }
    } on FirebaseException catch (e) {
      _toast('Gagal menyimpan: ${e.message ?? e.code}');
    } catch (e) {
      _toast('Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ------------------------------------------------------------------ build
  @override
  Widget build(BuildContext context) {
    final pos = _pos, at = _shotAt, raw = _raw;
    final Widget body;
    switch (_step) {
      case _Step.camera:
        body = CameraGpsView(
          live: _live,
          gpsMsg: _gpsMsg,
          busy: _busy,
          mobile: _mobile,
          onClose: () => Navigator.of(context).maybePop(),
          onShutter: _capture,
          onRefreshGps: _startGps,
        );
      case _Step.watermark:
        if (raw == null || pos == null || at == null) {
          body = const SizedBox.shrink();
        } else {
          body = WatermarkView(
            photo: raw,
            name: _name.text,
            cat: _cat,
            lat: pos.latitude,
            lng: pos.longitude,
            accuracy: pos.accuracy,
            at: at,
            verified: _verified,
            onRetake: _retake,
            onNext: () => setState(() => _step = _Step.form),
          );
        }
      case _Step.form:
        body = _form();
    }
    return PopScope(
      canPop: _step == _Step.camera && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: body,
    );
  }

  // ------------------------------------------------------- form "Catat Kunjungan"
  Widget _label(String t) => Text(t, style: bodyFont(weight: FontWeight.w600, lineHeight: 18, letterSpacing: 0.1));

  Widget _chip(String text, {required bool selected, required VoidCallback onTap, IconData? icon}) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: selected ? 12 : 13, vertical: selected ? 5 : 5),
          decoration: BoxDecoration(
            color: selected ? cBtn : cCard,
            borderRadius: BorderRadius.circular(99),
            border: selected ? null : Border.all(color: cBorder),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 14, color: cText), const SizedBox(width: 4)],
            Text(text,
                style: bodyFont(
                    size: 12, weight: FontWeight.w600, color: selected ? cOnBtn : cText, lineHeight: 16, letterSpacing: 0.2)),
          ]),
        ),
      );

  Widget _banner(Position pos) {
    final ok = _verified;
    final bg = ok ? kGpsOkBg : cCard;
    final fg = ok ? kGpsOkText : cText;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: ok ? null : Border.all(color: cBorder),
      ),
      child: Row(children: [
        Icon(ok ? Icons.gps_fixed : Icons.science_outlined, size: 20, color: fg),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ok
                ? m.Text('GPS Terverifikasi • Akurasi ±${pos.accuracy.round()}m',
                    style: bodyFont(weight: FontWeight.w600, color: fg, lineHeight: 18, letterSpacing: 0.1))
                : Text('Mode Uji • lokasi tidak terverifikasi',
                    style: bodyFont(weight: FontWeight.w600, color: fg, lineHeight: 18, letterSpacing: 0.1)),
            m.Text(latLngText(pos.latitude, pos.longitude), style: monoFont(color: fg)),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: ok ? kGpsOkChip : cMuted, borderRadius: BorderRadius.circular(99)),
          child: Text(ok ? 'Valid' : 'Uji',
              style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3)),
        ),
      ]),
    );
  }

  Widget _form() {
    final pos = _pos, raw = _raw, at = _shotAt;
    if (pos == null || raw == null || at == null) return const Scaffold(body: SizedBox.shrink());
    final quick = <PlaceCategory>[
      for (final n in ['Gunung', 'Pantai', 'Kafe', 'Museum', 'Landmark']) catByName(n),
    ];
    if (_cat != null && !quick.contains(_cat)) quick.insert(0, _cat!);
    final xp = _potentialXp;
    final missing = <String>[
      if (_name.text.trim().isEmpty) 'nama tempat',
      if (_cat == null) 'kategori',
    ];
    final dark = isDark.value;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          // header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
            decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                Material(
                  color: cCard,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _saving ? null : _goBack,
                    child: SizedBox(width: 40, height: 40, child: Icon(Icons.arrow_back, size: 20, color: cText)),
                  ),
                ),
                const SizedBox(width: 8),
                Text('Catat Kunjungan',
                    style: headFont(size: 17, weight: FontWeight.w700, lineHeight: 22, letterSpacing: -0.1)),
              ]),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: dark ? cBrandOrange.withAlpha(40) : const Color(0xFFFFEDE8),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: m.Text('Potensi +$xp XP',
                    style: bodyFont(size: 12, weight: FontWeight.w600, color: cLink, lineHeight: 14, letterSpacing: 0.3)),
              ),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _banner(pos),
                const SizedBox(height: 16),
                PhotoStampPreview(
                  photo: raw,
                  name: _name.text,
                  cat: _cat,
                  lat: pos.latitude,
                  lng: pos.longitude,
                  accuracy: pos.accuracy,
                  at: at,
                  onRetake: _saving ? null : _retake,
                ),
                const SizedBox(height: 8),
                Text('Foto diambil langsung dari kamera dengan watermark GPS otomatis sebagai bukti kunjungan sah.',
                    style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
                const SizedBox(height: 16),
                _label('Nama Tempat'),
                const SizedBox(height: 4),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  style: bodyFont(lineHeight: 20),
                  decoration: inset('Contoh: Kawah Bromo'),
                ),
                const SizedBox(height: 16),
                _label('Kategori Tempat'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in quick) _chip(c.name, selected: _cat == c, onTap: () => setState(() => _cat = c)),
                  _chip('Semua Kategori', selected: false, icon: Icons.grid_view, onTap: () async {
                    final c = await showCategorySheet(context, _cat);
                    if (c != null) setState(() => _cat = c);
                  }),
                ]),
                const SizedBox(height: 16),
                _label('Cerita Perjalanan'),
                const SizedBox(height: 4),
                TextField(
                  controller: _note,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 300,
                  style: bodyFont(lineHeight: 20),
                  decoration: inset('Ceritakan pengalamanmu di sini...').copyWith(counterText: ''),
                ),
                const SizedBox(height: 16),
                // Bagikan ke feed
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: cCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cBorder),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Bagikan ke Feed Komunitas',
                            style: bodyFont(size: 15, weight: FontWeight.w600, lineHeight: 20)),
                        Text('Tampilkan kunjungan ini kepada pengikutmu',
                            style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    _Toggle(on: _share, onChanged: (v) => setState(() => _share = v)),
                  ]),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: tealStyle(h: 48),
                  onPressed: _ready ? _save : null,
                  icon: _saving
                      ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: cOnBtn))
                      : const Icon(Icons.check_circle_outline, size: 20),
                  label: _saving
                      ? Text('Menyimpan...', style: bodyFont(weight: FontWeight.w600, color: cOnBtn, lineHeight: 18, letterSpacing: 0.1))
                      : m.Text('Simpan Kunjungan & Klaim +$xp XP',
                          style: bodyFont(weight: FontWeight.w600, color: cOnBtn, lineHeight: 18, letterSpacing: 0.1)),
                ),
                if (missing.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: m.Text('Lengkapi dulu: ${missing.join(', ')}.',
                        textAlign: TextAlign.center,
                        style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
                  ),
                const SizedBox(height: 16),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  final bool on;
  final ValueChanged<bool> onChanged;
  const _Toggle({required this.on, required this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onChanged(!on),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 44,
          height: 24,
          padding: const EdgeInsets.all(2),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(color: on ? cBrandOrange : cBorder, borderRadius: BorderRadius.circular(99)),
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          ),
        ),
      );
}
