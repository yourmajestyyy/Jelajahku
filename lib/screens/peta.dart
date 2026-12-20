import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart';
import 'detail_tempat.dart';

/// Peta Eksplorasiku: kartu peta + filter chip + Riwayat Kunjungan (desain Figma).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mc = MapController();
  String? _group; // nama CatGroup, null = semua
  int? _year; // null = semua tahun
  String? _selId;
  bool _verifiedOnly = false;
  bool _newestFirst = true;
  bool _fitted = false;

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
    super.dispose();
  }

  void _onData() {
    if (!_fitted && mounted && appState.mine.isNotEmpty) {
      _fitted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit(_visible()));
    }
  }

  List<Place> _visible() {
    final l = appState.mine
        .where((p) =>
            (_group == null || p.category.group.name == _group) &&
            (_year == null || p.date.year == _year) &&
            (!_verifiedOnly || p.verified))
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

  void _fit(List<Place> ps) {
    if (ps.isEmpty || !mounted) return;
    try {
      _mc.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(ps.map((p) => p.pos).toList()),
        padding: const EdgeInsets.all(48),
        maxZoom: 12,
      ));
    } catch (_) {}
  }

  void _refit() => WidgetsBinding.instance.addPostFrameCallback((_) => _fit(_visible()));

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
                  setState(() {
                    _selId = null;
                  });
                  _refit();
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header(int n, double km) => Container(
        decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Peta Eksplorasiku', style: headFont(size: 24, lineHeight: 30)),
                  const SizedBox(height: 2),
                  Text('$n tempat dikunjungi · ${_km(km)} km',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyFont(size: 13, color: cMuted)),
                ]),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _openFilter,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: cBorder),
                  ),
                  child: Icon(Icons.tune_rounded, size: 22, color: cText),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _mapCard(List<Place> ps) => Container(
        height: 256,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cBorder),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mc,
              options: MapOptions(
                initialCenter: const LatLng(-2.5, 118),
                initialZoom: 4,
                interactionOptions: InteractionOptions(
                  flags: InteractiveFlag.drag | InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
                ),
              ),
              children: [
                darkTiles(),
                MarkerLayer(markers: [
                  for (final p in ps)
                    Marker(
                      point: p.pos,
                      width: 48,
                      height: 48,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selId = p.id);
                          try {
                            _mc.move(p.pos, math.max(_mc.camera.zoom, 10.0));
                          } catch (_) {}
                        },
                        child: _Pin(p, selected: p.id == _selId),
                      ),
                    ),
                ]),
              ],
            ),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: GestureDetector(
              onTap: () => _fit(ps),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: cSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: cBorder),
                ),
                child: Icon(Icons.my_location, size: 18, color: cText),
              ),
            ),
          ),
        ]),
      );

  /// Gambar ilustrasi untuk kondisi kosong/error. Kalau aset belum dipasang, tampil teks biasa.
  Widget _emptyArt(String asset, String fallback) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              asset,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Panel(
                child: Text(fallback,
                    textAlign: TextAlign.center, style: bodyFont(size: 14, color: cMuted)),
              ),
            ),
          ),
        ),
      );

  Widget _thumb(Place p) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 64,
          height: 76,
          child: p.photo != null
              ? Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true)
              : Container(
                  color: cBorder,
                  child: Icon(p.category.icon, color: cMuted),
                ),
        ),
      );

  Widget _visit(Place p, double? leg) {
    final on = p.id == _selId;
    final sub = leg == null ? fmtDate(p.date) : '${fmtDate(p.date)} · ${_km(leg)} km';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p))),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? cBrandOrange : cBorder, width: on ? 1.5 : 1),
          ),
          child: Row(children: [
            _thumb(p),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headFont(size: 16, weight: FontWeight.w700, lineHeight: 22)),
                const SizedBox(height: 4),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyFont(size: 13, color: cMuted)),
              ]),
            ),
            if (p.verified) ...[
              const SizedBox(width: 8),
              const Icon(Icons.verified, size: 22, color: cBrandOrange),
            ],
          ]),
        ),
      ),
    );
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
          final years = all.map((p) => p.date.year).toSet().toList()..sort((a, b) => b.compareTo(a));

          return Column(children: [
            _header(all.length, totalKm),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _mapCard(ps),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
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
                            _chip('${g.short} (${all.where((p) => p.category.group == g).length})',
                                _group == g.name, () {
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
                  const SizedBox(height: 20),
                  Text('Riwayat Kunjungan', style: headFont(size: 18, weight: FontWeight.w700, lineHeight: 24)),
                  const SizedBox(height: 12),
                  if (appState.error != null)
                    _emptyArt('assets/images/empty_error.png', '${appState.error}')
                  else if (all.isEmpty)
                    _emptyArt('assets/images/empty_peta.png', 'Belum ada tempat di sini.\nTandai lewat tombol tambah di tengah.')
                  else if (ps.isEmpty)
                    Panel(
                      child: Text(
                        'Tidak ada kunjungan yang cocok dengan filter.',
                        textAlign: TextAlign.center,
                        style: bodyFont(size: 14, color: cMuted),
                      ),
                    )
                  else
                    for (final p in ps) _visit(p, legs[p.id]),
                ],
              ),
            ),
          ]);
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
