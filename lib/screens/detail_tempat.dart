import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import '../data.dart';
import '../posts.dart';
import '../repo.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart';
import 'post_detail.dart';
import 'public_profile.dart';
import 'tambah.dart';

/// Detail Tempat (desain Figma): foto, chip kategori, judul, 3 kartu info, tentang lokasi,
/// peta mini, progres achievement, postingan komunitas, dan tombol di bawah.
class DetailTempatScreen extends StatelessWidget {
  final Place place;
  const DetailTempatScreen(this.place, {super.key});

  bool get _mine => place.uid == appState.user?.uid;

  Widget _circleBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.only(left: 8),
          decoration: BoxDecoration(color: Colors.black.withAlpha(140), shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      );

  Future<void> _delete(BuildContext context) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cCard,
        title: const Text('Hapus tempat?'),
        content: const Text('Tempat ini akan dihapus dari jurnalmu dan tidak bisa dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: cDanger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.delete(place.id);
      nav.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Tempat dihapus')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
    }
  }

  void _share(BuildContext context) {
    Clipboard.setData(ClipboardData(
        text: '${place.name}\nhttps://www.google.com/maps?q=${place.pos.latitude},${place.pos.longitude}'));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tautan lokasi disalin')));
  }

  Widget _infoCard(String value, String label, {Color? valueColor}) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cBorder),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: headFont(size: 17, weight: FontWeight.w700, lineHeight: 22, color: valueColor)),
            const SizedBox(height: 2),
            Text(label, style: bodyFont(size: 13, color: cMuted)),
          ]),
        ),
      );

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: headFont(size: 16, weight: FontWeight.w700, lineHeight: 22)),
      );

  Widget _community(BuildContext context) => FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: Posts.col.where('placeName', isEqualTo: place.name).limit(6).get(),
        builder: (_, s) {
          final posts = (s.data?.docs ?? []).map(Post.fromDoc).where((p) => p.photo != null).toList();
          if (posts.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _section('Postingan Komunitas'),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final p in posts)
                    GestureDetector(
                      onTap: () =>
                          Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(p))),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true),
                      ),
                    ),
                ],
              ),
            ]),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final coord = coordText(place.pos.latitude, place.pos.longitude);
    final g = place.category.group.color;
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final a = achievementFor(place.category);
          final n = a.count(appState.mine);
          final t = a.tierFor(n);
          final hasNext = t + 1 < a.needs.length;
          final target = hasNext ? a.needs[t + 1] : a.needs.last;
          return Column(children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                Stack(children: [
                  PlacePhoto(place, height: 256),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withAlpha(110), Colors.transparent],
                          stops: const [0, 0.45],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                        child: Row(children: [
                          _circleBtn(Icons.arrow_back, () => Navigator.pop(context)),
                          const Spacer(),
                          _circleBtn(Icons.share_outlined, () => _share(context)),
                          if (_mine) _circleBtn(Icons.delete_outline, () => _delete(context)),
                        ]),
                      ),
                    ),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: g.withAlpha(40), borderRadius: BorderRadius.circular(99)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(place.category.icon, size: 14, color: g),
                          const SizedBox(width: 5),
                          Text(place.category.name,
                              style: bodyFont(size: 12, weight: FontWeight.w700, color: g)),
                        ]),
                      ),
                      const Spacer(),
                      Icon(place.verified ? Icons.verified : Icons.science_outlined,
                          size: 16, color: place.verified ? cGreen : cMuted),
                      const SizedBox(width: 4),
                      Text(place.verified ? 'Terverifikasi GPS' : 'Mode Uji',
                          style: bodyFont(size: 13, weight: FontWeight.w700, color: cMuted)),
                    ]),
                    const SizedBox(height: 12),
                    Text(place.name, style: headFont(size: 28, lineHeight: 34)),
                    const SizedBox(height: 6),
                    Text(coord, style: bodyFont(size: 14, color: cMuted)),
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () => openProfile(context, place.uid, place.userName),
                      child: Text('oleh @${place.userName} · ${fmtDate(place.date)}, ${fmtTime(place.date)}',
                          style: bodyFont(size: 13, color: cLink)),
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      _infoCard(place.accuracy > 0 ? '±${place.accuracy.round()} m' : '-', 'Akurasi GPS'),
                      const SizedBox(width: 12),
                      _infoCard(place.verified ? 'GPS ✓' : 'Uji', 'Verifikasi'),
                      const SizedBox(width: 12),
                      _infoCard('+50 XP', 'Hadiah', valueColor: cLink),
                    ]),
                    const SizedBox(height: 20),
                    _section('Tentang Lokasi'),
                    Text(
                      place.note.isNotEmpty ? place.note : 'Belum ada catatan untuk tempat ini.',
                      style: bodyFont(size: 14, lineHeight: 21, color: place.note.isNotEmpty ? cText : cMuted),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: cCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cBorder),
                      ),
                      child: Column(children: [
                        SizedBox(height: 160, child: MiniMap(place)),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(children: [
                            Icon(Icons.location_on, size: 18, color: cBrandOrange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(coord, style: bodyFont(size: 14, weight: FontWeight.w600)),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                    ClipboardData(text: '${place.pos.latitude}, ${place.pos.longitude}'));
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(const SnackBar(content: Text('Koordinat disalin')));
                              },
                              icon: const Icon(Icons.copy, size: 16),
                              label: const Text('Salin'),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cBorder),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: (t >= 0 ? tierColors[t] : cMuted).withAlpha(40),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(a.icon, color: t >= 0 ? tierColors[t] : cMuted),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(a.title, style: headFont(size: 15, weight: FontWeight.w700, lineHeight: 20)),
                              Text(t >= 0 ? 'Tier ${tierNames[t]} aktif' : 'Belum terbuka',
                                  style: bodyFont(size: 12, color: cMuted)),
                            ]),
                          ),
                          Text('$n / $target', style: bodyFont(size: 13, weight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 12),
                        GradBar(n / target),
                        if (hasNext) ...[
                          const SizedBox(height: 6),
                          Text('Tersisa ${target - n} ${a.unit} lagi menuju ${tierNames[t + 1]}!',
                              style: bodyFont(size: 12, color: cGreen)),
                        ],
                      ]),
                    ),
                    _community(context),
                  ]),
                ),
              ]),
            ),
            // Tombol bawah
            Container(
              decoration: BoxDecoration(color: cBg, border: Border(top: BorderSide(color: cBorder))),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: FilledButton.icon(
                    style: tealStyle(h: 52),
                    onPressed: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlaceScreen())),
                    icon: const Icon(Icons.photo_camera_outlined, size: 20),
                    label: const Text('Catat Kunjungan Baru (+50 XP)'),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
