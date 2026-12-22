import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart';
import 'detail_tempat.dart';

/// Peta Eksplorasiku: peta layar penuh + daftar kunjungan.
/// Layar lebar (desktop/tablet): daftar di panel kiri seperti Strava.
/// Layar sempit (HP): daftar di lembar yang bisa ditarik dari bawah.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const double _rowH = 112;

  final _mc = MapController();
  final _sc = ScrollController();
  final _qc = TextEditingController();
  String _query = '';
  String? _group; // nama CatGroup, null = semua
  int? _year; // null = semua tahun
  String? _selId;
  bool _verifiedOnly = false;
  bool _newestFirst = true;
  bool _showPins = true; // false = peta saja
  bool _panelOpen = true; // panel kiri (layar lebar)
  bool _fitted = false;
  bool _wide = true;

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
    _sc.dispose();
    _qc.dispose();
    super.dispose();
  }

  void _onData() {
    if (!_fitted && mounted && appState.mine.isNotEmpty) {
      _fitted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    }
  }

  // ---------- data ----------
  List<Place> _visible() {
    final l = appState.mine
        .where((p) =>
            (_group == null || p.category.group.name == _group) &&
            (_year == null || p.date.year == _year) &&
            (!_verifiedOnly || p.verified) &&
            (_query.isEmpty || p.name.toLowerCase().contains(_query)))
        .toList();
    l.sort((a, b) => _newestFirst ? b.date.compareTo(a.date) : a.date.compareTo(b.date));
    return l;
  }

  /// Jarak tiap kunjungan dari kunjungan sebelumnya (km). Kunjungan pertama tidak punya.
  Map<String, double> _legs(List<Place> all) {
    final s = [...all]..sort((a, b) => a.date.compareTo(b.date));
    final out = <String, double>{};
    for (var i = 1; i < s.length; i++) {
      out[s[i].id] = const Distance().distance(s[i - 1].pos, s[i].pos) / 1000;
    }
    return out;
  }

  String _km(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  Place? _sel(List<Place> ps) {
    for (final p in ps) {
      if (p.id == _selId) return p;
    }
    return null;
  }

  // ---------- kamera ----------
  void _fit() {
    if (!mounted) return;
    final ps = _visible();
    try {
      if (ps.isEmpty) {
        _mc.move(const LatLng(-2.5, 118), 4);
        return;
      }
      _mc.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(ps.map((p) => p.pos).toList()),
        padding: const EdgeInsets.all(64),
        maxZoom: 12,
      ));
    } catch (_) {}
  }

  void _refit() => WidgetsBinding.instance.addPostFrameCallback((_) => _fit());

  void _zoom(double d) {
    try {
      final cam = _mc.camera;
      _mc.move(cam.center, math.min(18.0, math.max(2.0, cam.zoom + d)));
    } catch (_) {}
  }

  void _select(Place p) {
    setState(() => _selId = p.id);
    try {
      _mc.move(p.pos, math.max(_mc.camera.zoom, 12.0));
    } catch (_) {}
    if (_wide) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final i = _visible().indexWhere((x) => x.id == p.id);
        if (i < 0 || !_sc.hasClients) return;
        _sc.animateTo(
          math.min(i * _rowH, _sc.position.maxScrollExtent),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      });
    }
  }

  void _openDetail(Place p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p)));

  // ---------- potongan UI kecil ----------
  Widget _chip(String label, bool on, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? cBtn : cCard,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: on ? cBtn : cBorder),
            ),
            child: Text(label,
                maxLines: 1,
                style: bodyFont(size: 13, weight: FontWeight.w600, color: on ? Colors.white : cText)),
          ),
        ),
      );

  Widget _roundBtn(IconData icon, VoidCallback onTap, {double size = 44}) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: cSurface,
            shape: BoxShape.circle,
            border: Border.all(color: cBorder),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(35), blurRadius: 6)],
          ),
          child: Icon(icon, size: size * 0.5, color: cText),
        ),
      );

  Widget _ctl(IconData icon, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: _roundBtn(icon, onTap, size: 42),
      );

  Widget _controls() => Column(mainAxisSize: MainAxisSize.min, children: [
        _ctl(Icons.my_location, _fit),
        _ctl(Icons.add, () => _zoom(1)),
        _ctl(Icons.remove, () => _zoom(-1)),
      ]);

  Widget _attribution() => Text('© OpenStreetMap contributors', style: bodyFont(size: 9, color: cMuted));

  Widget _pinsToggle(int n) => GestureDetector(
        onTap: () => setState(() {
          _showPins = !_showPins;
          _selId = null;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: cSurface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: _showPins ? cBrandOrange : cBorder, width: _showPins ? 1.5 : 1),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(35), blurRadius: 6)],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(_showPins ? Icons.location_on : Icons.location_off_outlined,
                size: 18, color: _showPins ? cBrandOrange : cMuted),
            const SizedBox(width: 6),
            Text(_showPins ? 'Submit saya ($n)' : 'Tampilkan submit saya',
                style: bodyFont(size: 13, weight: FontWeight.w600, color: _showPins ? cText : cMuted)),
          ]),
        ),
      );

  void _openFilter() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Filter Peta', style: headFont(size: 18, lineHeight: 24)),
              const SizedBox(height: 16),
              Text('Urutkan riwayat', style: bodyFont(size: 13, weight: FontWeight.w600, color: cMuted)),
              const SizedBox(height: 8),
              Row(children: [
                _chip('Terbaru', _newestFirst, () {
                  setS(() => _newestFirst = true);
                  setState(() {});
                }),
                _chip('Terlama', !_newestFirst, () {
                  setS(() => _newestFirst = false);
                  setState(() {});
                }),
              ]),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: cBrandOrange,
                title: Text('Hanya terverifikasi GPS', style: bodyFont(size: 15, weight: FontWeight.w600)),
                value: _verifiedOnly,
                onChanged: (v) {
                  setS(() => _verifiedOnly = v);
                  setState(() => _selId = null);
                  _refit();
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _emptyArt(String asset, String fallback) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              asset,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Panel(
                child: Text(fallback, textAlign: TextAlign.center, style: bodyFont(size: 14, color: cMuted)),
              ),
            ),
          ),
        ),
      );

  Widget _emptyBlock(List<Place> all) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: appState.error != null
            ? _emptyArt('assets/images/empty_error.png', '${appState.error}')
            : all.isEmpty
                ? _emptyArt('assets/images/empty_peta.png',
                    'Belum ada tempat di sini.\nTandai lewat tombol tambah di tengah.')
                : Center(
                    child: Text('Tidak ada kunjungan yang cocok dengan filter.',
                        textAlign: TextAlign.center, style: bodyFont(size: 14, color: cMuted)),
                  ),
      );

  Widget _thumb(Place p) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 64,
          height: 76,
          child: p.photo != null
              ? Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true)
              : Container(color: cBorder, child: Icon(p.category.icon, color: cMuted)),
        ),
      );

  /// Satu baris riwayat. Tinggi total harus _rowH (112): kartu 100 + jarak 12.
  Widget _visit(Place p, double? leg) {
    final on = p.id == _selId;
    final sub = leg == null ? fmtDate(p.date) : '${fmtDate(p.date)} · ${_km(leg)} km';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(p),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? cBrandOrange : cBorder, width: on ? 1.5 : 1),
          ),
          child: Row(children: [
            _thumb(p),
            const SizedBox(width: 14),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headFont(size: 16, weight: FontWeight.w700, lineHeight: 22)),
                const SizedBox(height: 4),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyFont(size: 13, color: cMuted)),
                if (p.verified) ...[
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.verified, size: 14, color: cBrandOrange),
                    const SizedBox(width: 4),
                    Text('Terverifikasi GPS', style: bodyFont(size: 12, color: cMuted)),
                  ]),
                ],
              ]),
            ),
            GestureDetector(
              onTap: () => _openDetail(p),
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(Icons.chevron_right, color: cMuted),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ---------- panel daftar ----------
  Widget _panelHeader(List<Place> all, int shown, double totalKm, {required bool sheet}) {
    final years = all.map((p) => p.date.year).toSet().toList()..sort((a, b) => b.compareTo(a));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (sheet)
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: cBorder, borderRadius: BorderRadius.circular(99)),
          ),
        ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, sheet ? 6 : 14, 16, 12),
        child: Row(children: [
          if (!sheet && Navigator.canPop(context)) ...[
            _roundBtn(Icons.arrow_back, () => Navigator.pop(context)),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Peta Eksplorasiku', style: headFont(size: 22, lineHeight: 28)),
              const SizedBox(height: 2),
              Text('${all.length} tempat dikunjungi · ${_km(totalKm)} km',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyFont(size: 13, color: cMuted)),
            ]),
          ),
          const SizedBox(width: 12),
          _roundBtn(Icons.tune_rounded, _openFilter),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          controller: _qc,
          onChanged: (v) {
            setState(() {
              _query = v.trim().toLowerCase();
              _selId = null;
            });
            _refit();
          },
          decoration: inset('Cari tempat...', icon: Icons.search),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 34,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            _chip('Semua (${all.length})', _group == null && _year == null, () {
              setState(() {
                _group = null;
                _year = null;
                _selId = null;
              });
              _refit();
            }),
            for (final g in catGroups)
              if (all.any((p) => p.category.group == g))
                _chip('${g.short} (${all.where((p) => p.category.group == g).length})', _group == g.name, () {
                  setState(() {
                    _group = _group == g.name ? null : g.name;
                    _selId = null;
                  });
                  _refit();
                }),
            for (final y in years)
              _chip('$y', _year == y, () {
                setState(() {
                  _year = _year == y ? null : y;
                  _selId = null;
                });
                _refit();
              }),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text('Riwayat Kunjungan ($shown)', style: headFont(size: 17, weight: FontWeight.w700, lineHeight: 24)),
      ),
      const SizedBox(height: 12),
    ]);
  }

  Widget _widePanel(List<Place> all, List<Place> ps, Map<String, double> legs, double totalKm) => Container(
        width: 380,
        decoration: BoxDecoration(color: cBg, border: Border(right: BorderSide(color: cBorder))),
        child: SafeArea(
          right: false,
          child: Column(children: [
            _panelHeader(all, ps.length, totalKm, sheet: false),
            Expanded(
              child: ps.isEmpty
                  ? SingleChildScrollView(child: _emptyBlock(all))
                  : ListView.builder(
                      controller: _sc,
                      itemExtent: _rowH,
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: ps.length,
                      itemBuilder: (_, i) => _visit(ps[i], legs[ps[i].id]),
                    ),
            ),
          ]),
        ),
      );

  Widget _sheet(List<Place> all, List<Place> ps, Map<String, double> legs, double totalKm) =>
      DraggableScrollableSheet(
        initialChildSize: 0.17,
        minChildSize: 0.17,
        maxChildSize: 0.9,
        snap: true,
        snapSizes: const [0.17, 0.5, 0.9],
        builder: (ctx, sc) => Container(
          decoration: BoxDecoration(
            color: cBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(top: BorderSide(color: cBorder)),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 12)],
          ),
          child: CustomScrollView(controller: sc, slivers: [
            SliverToBoxAdapter(child: _panelHeader(all, ps.length, totalKm, sheet: true)),
            if (ps.isEmpty)
              SliverToBoxAdapter(child: _emptyBlock(all))
            else
              SliverFixedExtentList(
                itemExtent: _rowH,
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _visit(ps[i], legs[ps[i].id]),
                  childCount: ps.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ]),
        ),
      );

  // ---------- peta ----------
  Widget _map(List<Place> ps) => FlutterMap(
        mapController: _mc,
        options: MapOptions(
          initialCenter: const LatLng(-2.5, 118),
          initialZoom: 4,
          minZoom: 2,
          maxZoom: 18,
          interactionOptions: InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          onMapReady: _fit,
          onTap: (_, __) {
            if (_selId != null) setState(() => _selId = null);
          },
        ),
        children: [
          darkTiles(),
          if (_showPins)
            MarkerLayer(markers: [
              for (final p in ps)
                Marker(
                  point: p.pos,
                  width: 48,
                  height: 48,
                  child: GestureDetector(onTap: () => _select(p), child: _Pin(p, selected: p.id == _selId)),
                ),
            ]),
        ],
      );

  /// Kartu detail di atas peta (tampilan lama): chip, nama, koordinat, foto, tombol detail.
  Widget _selFull(Place p) {
    final g = p.category.group.color;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 14)],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: g.withAlpha(40), borderRadius: BorderRadius.circular(99)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(p.category.icon, size: 14, color: g),
              const SizedBox(width: 5),
              Text(p.category.name, style: bodyFont(size: 12, weight: FontWeight.w700, color: g)),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(99)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(p.verified ? Icons.verified : Icons.science_outlined,
                  size: 14, color: p.verified ? cGreen : cMuted),
              const SizedBox(width: 5),
              Text(p.verified ? 'Terverifikasi' : 'Mode Uji',
                  style: bodyFont(size: 12, weight: FontWeight.w700, color: cMuted)),
            ]),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _selId = null),
            child: Icon(Icons.close, size: 20, color: cMuted),
          ),
        ]),
        const SizedBox(height: 10),
        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: headFont(size: 22, lineHeight: 28)),
        const SizedBox(height: 2),
        Text(coordText(p.pos.latitude, p.pos.longitude), style: bodyFont(size: 13, color: cMuted)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(children: [
            PlacePhoto(p, height: 140),
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.black.withAlpha(150), borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.schedule, size: 14, color: Colors.white),
                  const SizedBox(width: 5),
                  Text('Dikunjungi ${timeAgo(p.date)}',
                      style: bodyFont(size: 12, weight: FontWeight.w700, color: Colors.white)),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: tealStyle(h: 48),
          onPressed: () => _openDetail(p),
          icon: const Icon(Icons.arrow_forward, size: 18),
          label: const Text('Lihat Detail Tempat'),
        ),
      ]),
    );
  }

  /// Kartu ringkas (layar sempit).
  Widget _selCompact(Place p) => GestureDetector(
        onTap: () => _openDetail(p),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cBorder),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 10)],
          ),
          child: Row(children: [
            _thumb(p),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headFont(size: 16, weight: FontWeight.w700, lineHeight: 22)),
                const SizedBox(height: 4),
                Text('${p.category.name} · ${fmtDate(p.date)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyFont(size: 13, color: cMuted)),
              ]),
            ),
            Icon(Icons.chevron_right, color: cMuted),
          ]),
        ),
      );

  Widget _mapArea(List<Place> ps, {required bool wide, required double sheetH}) {
    final sel = _showPins ? _sel(ps) : null;
    return Stack(children: [
      Positioned.fill(child: _map(ps)),
      // Baris atas: kembali (layar sempit) + pilihan peta saja / dengan submit
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              if (!wide && Navigator.canPop(context)) ...[
                _roundBtn(Icons.arrow_back, () => Navigator.pop(context)),
                const SizedBox(width: 10),
              ],
              _pinsToggle(ps.length),
            ]),
          ),
        ),
      ),
      if (wide)
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: Center(
            child: GestureDetector(
              onTap: () => setState(() => _panelOpen = !_panelOpen),
              child: Container(
                width: 22,
                height: 64,
                decoration: BoxDecoration(
                  color: cSurface,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
                  border: Border.all(color: cBorder),
                ),
                child: Icon(_panelOpen ? Icons.chevron_left : Icons.chevron_right, size: 20, color: cText),
              ),
            ),
          ),
        ),
      Positioned(
        right: 14,
        bottom: wide ? 28 : sheetH + 16 + (sel != null ? 100 : 0),
        child: _controls(),
      ),
      Positioned(right: 8, bottom: wide ? 6 : sheetH + 2, child: _attribution()),
      if (sel != null && wide)
        Positioned(
          left: 24,
          right: 72,
          bottom: 20,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: _selFull(sel)),
          ),
        ),
      if (sel != null && !wide)
        Positioned(left: 12, right: 12, bottom: sheetH + 12, child: _selCompact(sel)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final all = appState.mine;
          final ps = _visible();
          final legs = _legs(all);
          final totalKm = legs.values.fold<double>(0, (a, b) => a + b);
          return LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth >= 720;
            _wide = wide;
            if (wide) {
              return Row(children: [
                if (_panelOpen) _widePanel(all, ps, legs, totalKm),
                Expanded(child: _mapArea(ps, wide: true, sheetH: 0)),
              ]);
            }
            final sheetH = c.maxHeight * 0.17;
            return Stack(fit: StackFit.expand, children: [
              Positioned.fill(child: _mapArea(ps, wide: false, sheetH: sheetH)),
              _sheet(all, ps, legs, totalKm),
            ]);
          });
        },
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  final Place p;
  final bool selected;
  const _Pin(this.p, {required this.selected});

  @override
  Widget build(BuildContext context) {
    final size = selected ? 42.0 : 34.0;
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: cBrandOrange,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(70), blurRadius: 6)],
        ),
        child: Icon(p.category.icon, size: selected ? 21 : 17, color: const Color(0xFF060606)),
      ),
    );
  }
}
