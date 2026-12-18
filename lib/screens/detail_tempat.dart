import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import 'package:flutter/services.dart';
import '../data.dart';
import '../repo.dart';
import '../theme.dart';
import 'public_profile.dart';
import '../widgets.dart';

class DetailTempatScreen extends StatelessWidget {
  final Place place;
  const DetailTempatScreen(this.place, {super.key});

  bool get _mine => place.uid == appState.user?.uid;

  Widget _circleBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: Colors.black.withAlpha(140), shape: BoxShape.circle),
          child: Icon(icon, size: 20),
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

  @override
  Widget build(BuildContext context) {
    final coord = coordText(place.pos.latitude, place.pos.longitude);
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final a = achievementFor(place.category);
          final n = a.count(appState.mine);
          final t = a.tierFor(n);
          final hasNext = t + 1 < a.needs.length;
          final target = hasNext ? a.needs[t + 1] : a.needs.last;
          return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            Stack(children: [
              PlacePhoto(place, height: 320),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withAlpha(120), Colors.transparent, cBg.withAlpha(200)],
                      stops: const [0, 0.5, 1],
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
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(children: [
                      _circleBtn(Icons.arrow_back_ios_new, () => Navigator.pop(context)),
                      const Spacer(),
                      if (_mine) _circleBtn(Icons.delete_outline, () => _delete(context)),
                    ]),
                  ),
                ),
              ),
              Positioned(left: 16, bottom: 14, child: VerifiedBadge(place.verified, onDark: true)),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(place.category.name, color: place.category.group.color, icon: place.category.icon),
                  Pill('${fmtDate(place.date)}, ${fmtTime(place.date)}', color: cMuted, icon: Icons.calendar_today),
                ]),
                const SizedBox(height: 12),
                Text(place.name, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.location_on, size: 18, color: cTealLight),
                  const SizedBox(width: 6),
                  Expanded(child: Text(coord, style: TextStyle(color: cMuted, fontSize: 14))),
                ]),
                const SizedBox(height: 4),
                GestureDetector(
  onTap: () => openProfile(context, place.uid, place.userName),
  child: Text('oleh @${place.userName}', style: TextStyle(color: cTealLight, fontSize: 12.5)),
),
                const SizedBox(height: 16),
                if (place.note.isNotEmpty) ...[
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(Icons.edit_note, color: cTealLight),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text('Catatan Perjalanan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        ),
                        Pill('Jurnal', color: cTealLight),
                      ]),
                      const SizedBox(height: 10),
                      Text('“${place.note}”', style: const TextStyle(fontSize: 15, height: 1.5)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],
                Panel(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Column(children: [
                      SizedBox(height: 170, child: MiniMap(place)),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('Koordinat Geografis', style: TextStyle(fontSize: 12, color: cMuted)),
                              const SizedBox(height: 2),
                              Text(coord, style: const TextStyle(fontWeight: FontWeight.w700)),
                              if (place.accuracy > 0)
                                Text('Akurasi GPS ±${place.accuracy.round()} m',
                                    style: TextStyle(fontSize: 12, color: cMuted)),
                            ]),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: cTealLight,
                              side: BorderSide(color: cTealLight.withAlpha(120)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(
                                  text: '${place.pos.latitude}, ${place.pos.longitude}'));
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
                ),
                const SizedBox(height: 12),
                Panel(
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
                          Text(a.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          Text(t >= 0 ? 'Tier ${tierNames[t]} aktif' : 'Belum terbuka',
                              style: TextStyle(fontSize: 12.5, color: cMuted)),
                        ]),
                      ),
                      const Pill('+50 XP', color: cOrange, icon: Icons.bolt),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Text(hasNext ? 'Kemajuan menuju Tier ${tierNames[t + 1]}' : 'Tier tertinggi tercapai',
                          style: TextStyle(fontSize: 12.5, color: cMuted)),
                      const Spacer(),
                      Text('$n / $target', style: const TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 6),
                    GradBar(n / target),
                    if (hasNext) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text('Tersisa ${target - n} ${a.unit} lagi!',
                            style: const TextStyle(fontSize: 12, color: cGreen)),
                      ),
                    ],
                  ]),
                ),
                if (_mine) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    style: ghostStyle(color: cDanger),
                    onPressed: () => _delete(context),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    label: const Text('Hapus Tempat'),
                  ),
                ],
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
