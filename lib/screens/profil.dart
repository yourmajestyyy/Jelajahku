import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import '../data.dart';
import '../posts.dart';
import '../social.dart';
import '../theme.dart';
import '../tr.dart';
import '../widgets.dart';
import 'achievement_collection.dart';
import 'detail_tempat.dart';
import 'feed_common.dart';
import 'feed_sosial.dart';
import 'post_detail.dart';
import 'public_profile.dart';

/// Profil Explorer (desain Figma): header, statistik, bio, kartu lencana, tab Postingan/Tempat/Tersimpan.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _tab = 0;

  // ---------- util ----------
  String _n(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  String _topTiers(List<Place> ps) {
    final l = <(int, String)>[];
    for (final a in achievements) {
      final t = a.tierOf(ps);
      if (t >= 0) l.add((t, '${tierNames[t]} ${a.title}'));
    }
    if (l.isEmpty) return 'Belum ada lencana terbuka';
    l.sort((x, y) => y.$1.compareTo(x.$1));
    return l.take(2).map((e) => e.$2).join(' · ');
  }

  void _soon(String what) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$what segera hadir')));

  // ---------- aksi ----------
  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cCard,
        title: const Text('Keluar?'),
        content: const Text('Kamu harus masuk lagi untuk melanjutkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar', style: TextStyle(color: cDanger)),
          ),
        ],
      ),
    );
    if (ok == true) await FirebaseAuth.instance.signOut();
  }

  void _language() => showModalBottomSheet<void>(
        context: context,
        builder: (c) => ListView(children: [
          for (final e in langNames.entries)
            ListTile(
              title: Text(e.value),
              trailing: e.key == lang.value ? const Icon(Icons.check, color: cBrandOrange) : null,
              onTap: () {
                lang.value = e.key;
                Navigator.pop(c);
              },
            ),
        ]),
      );

  void _settings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: Icon(isDark.value ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: cText),
              title: Text(isDark.value ? 'Mode terang' : 'Mode gelap'),
              onTap: () {
                Navigator.pop(ctx);
                isDark.value = !isDark.value;
              },
            ),
            ListTile(
              leading: Icon(Icons.language, color: cText),
              title: Text('${tr('Bahasa')}: ${langNames[lang.value]}'),
              onTap: () {
                Navigator.pop(ctx);
                _language();
              },
            ),
            ListTile(
              leading: Icon(Icons.lock_outline, color: cText),
              title: const Text('Profil publik dan privasi'),
              onTap: () {
                Navigator.pop(ctx);
                openProfile(context, Social.me, appState.userName);
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: cDanger),
              title: const Text('Keluar', style: TextStyle(color: cDanger)),
              onTap: () {
                Navigator.pop(ctx);
                _logout();
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _edit(String un, String bio) {
    final u = TextEditingController(text: un);
    final b = TextEditingController(text: bio);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 20, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Edit Profil', style: headFont(size: 18, lineHeight: 24)),
          const SizedBox(height: 16),
          TextField(controller: u, maxLength: 20, decoration: inset('Username', icon: Icons.alternate_email)),
          const SizedBox(height: 8),
          TextField(controller: b, maxLength: 150, maxLines: 3, decoration: inset('Bio')),
          const SizedBox(height: 12),
          FilledButton(
            style: tealStyle(h: 48),
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final msg = ScaffoldMessenger.of(context);
              final nu = u.text.trim().replaceAll('@', '').toLowerCase();
              String? err;
              if (nu.isNotEmpty && nu != un) err = await Social.setUsername(nu);
              if (err == null) {
                await Social.user(Social.me).set({'bio': b.text.trim()}, SetOptions(merge: true));
              }
              if (err != null) {
                msg.showSnackBar(SnackBar(content: Text(err)));
                return;
              }
              nav.pop();
            },
            child: const Text('Simpan'),
          ),
        ]),
      ),
    ).whenComplete(() {
      u.dispose();
      b.dispose();
    });
  }

  // ---------- bagian UI ----------
  Widget _round(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.only(left: 8),
          decoration: BoxDecoration(color: cCard, shape: BoxShape.circle, border: Border.all(color: cBorder)),
          child: Icon(icon, size: 20, color: cText),
        ),
      );

  Widget _topBar(String handle) => Container(
        decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(children: [
              Expanded(
                child: Text(handle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headFont(size: 20, lineHeight: 26)),
              ),
              _round(Icons.add_box_outlined,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewPostScreen()))),
              _round(Icons.chat_bubble_outline, () => _soon('Chat')),
              _round(Icons.settings_outlined, _settings),
            ]),
          ),
        ),
      );

  Widget _stat(String value, String label, {VoidCallback? onTap}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(value, style: headFont(size: 18, weight: FontWeight.w700, lineHeight: 24)),
          const SizedBox(height: 2),
          Text(label, style: bodyFont(size: 13, color: cMuted)),
        ]),
      );

  Widget _levelChip() {
    final dark = isDark.value;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? cXpChipBg : const Color(0xFFFFDBD0),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text('Lv.${appState.level} · ${_n(appState.xp)} XP',
          maxLines: 1,
          style: bodyFont(
              size: 12, weight: FontWeight.w600, color: dark ? cXpChipText : const Color(0xFF852400))),
    );
  }

  Widget _header(String un, String bio) {
    final name = appState.userName;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          InitialAvatar(name, size: 84, ring: true),
          const SizedBox(width: 20),
          Expanded(
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _stat(_n(appState.mine.length), 'Tempat'),
              StreamBuilder<List<String>>(
                stream: Social.ids(Social.me, 'followers'),
                builder: (_, s) => _stat(_n(s.data?.length ?? 0), 'Pengikut',
                    onTap: () => openProfile(context, Social.me, name)),
              ),
              StreamBuilder<List<String>>(
                stream: Social.ids(Social.me, 'following'),
                builder: (_, s) => _stat(_n(s.data?.length ?? 0), 'Mengikuti',
                    onTap: () => openProfile(context, Social.me, name)),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Flexible(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: headFont(size: 20, lineHeight: 26)),
          ),
          const SizedBox(width: 8),
          _levelChip(),
        ]),
        const SizedBox(height: 6),
        Text(bio.isEmpty ? 'Belum ada bio. Ketuk Edit Profil untuk menambahkan.' : bio,
            style: bodyFont(size: 14, lineHeight: 20, color: bio.isEmpty ? cMuted : cText)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: cText,
                backgroundColor: cCard,
                side: BorderSide(color: cBorder),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              onPressed: () => _edit(un, bio),
              child: const Text('Edit Profil'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              style: tealStyle(h: 44),
              onPressed: () => openProfile(context, Social.me, name),
              child: const Text('Profil Publik'),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementCollectionScreen())),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cBorder),
            ),
            child: Row(children: [
              const Icon(Icons.emoji_events, size: 26, color: cBrandOrange),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${appState.badgeCount} Lencana Explorer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: headFont(size: 15, weight: FontWeight.w700, lineHeight: 20)),
                  const SizedBox(height: 2),
                  Text(_topTiers(appState.mine),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bodyFont(size: 12, color: cMuted)),
                ]),
              ),
              Icon(Icons.chevron_right, color: cMuted),
            ]),
          ),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }

  Widget _tabBar() {
    const labels = ['Postingan', 'Tempat', 'Tersimpan'];
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: cBorder))),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _tab = i),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: _tab == i ? cBrandOrange : Colors.transparent, width: 2)),
                ),
                child: Text(labels[i],
                    style: bodyFont(size: 14, weight: FontWeight.w600, color: _tab == i ? cText : cMuted)),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _tile(Uint8List? photo, IconData fallback, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: photo != null
              ? Image.memory(photo, fit: BoxFit.cover, gaplessPlayback: true)
              : Container(color: cCard, child: Icon(fallback, color: cMuted)),
        ),
      );

  Widget _grid(List<Widget> tiles, String empty) => tiles.isEmpty
      ? Padding(
          padding: const EdgeInsets.all(32),
          child: Center(child: Text(empty, textAlign: TextAlign.center, style: bodyFont(size: 14, color: cMuted))),
        )
      : GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: tiles,
        );

  Widget _postTile(Post p) => _tile(
      p.photo,
      Icons.image_not_supported_outlined,
      () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(p))));

  Widget _postsTab() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: Posts.col.where('uid', isEqualTo: Social.me).snapshots(),
        builder: (_, s) {
          final list = (s.data?.docs ?? []).map(Post.fromDoc).toList()
            ..sort((a, b) => (b.at ?? DateTime(2000)).compareTo(a.at ?? DateTime(2000)));
          return _grid([for (final p in list) _postTile(p)], 'Belum ada postingan.\nBagikan momen perjalananmu lewat tombol +.');
        },
      );

  Widget _placesTab() {
    final l = [...appState.mine]..sort((a, b) => b.date.compareTo(a.date));
    return _grid(
      [
        for (final p in l)
          _tile(p.photo, p.category.icon,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p)))),
      ],
      'Belum ada tempat.\nTandai lewat tombol tambah di tengah.',
    );
  }

  Widget _savedTab() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: Social.user(Social.me).collection('saved').snapshots(),
        builder: (_, s) {
          final ids = (s.data?.docs ?? []).map((d) => d.id).toList()..sort();
          return _SavedGrid(ids: ids, tileBuilder: _postTile, gridBuilder: _grid);
        },
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: Social.user(Social.me).snapshots(),
          builder: (_, d) {
            final m = d.data?.data() ?? {};
            final un = (m['username'] ?? '') as String;
            final bio = (m['bio'] ?? '') as String;
            return Column(children: [
              _topBar(un.isEmpty ? appState.userName : '@$un'),
              Expanded(
                child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                  _header(un, bio),
                  _tabBar(),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _tab == 0 ? _postsTab() : (_tab == 1 ? _placesTab() : _savedTab()),
                  ),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

/// Memuat postingan yang disimpan berdasarkan daftar id (hanya memuat ulang kalau daftar id berubah).
class _SavedGrid extends StatefulWidget {
  final List<String> ids;
  final Widget Function(Post) tileBuilder;
  final Widget Function(List<Widget>, String) gridBuilder;
  const _SavedGrid({required this.ids, required this.tileBuilder, required this.gridBuilder});

  @override
  State<_SavedGrid> createState() => _SavedGridState();
}

class _SavedGridState extends State<_SavedGrid> {
  late Future<List<Post>> _f = _load();

  Future<List<Post>> _load() async {
    final docs = await Future.wait(widget.ids.map((id) => Posts.col.doc(id).get()));
    return [for (final d in docs) if (d.exists) Post.fromDoc(d)];
  }

  @override
  void didUpdateWidget(covariant _SavedGrid old) {
    super.didUpdateWidget(old);
    if (old.ids.join(',') != widget.ids.join(',')) _f = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Post>>(
        future: _f,
        builder: (_, s) => widget.gridBuilder(
          [for (final p in s.data ?? <Post>[]) widget.tileBuilder(p)],
          s.connectionState == ConnectionState.waiting ? '' : 'Belum ada postingan tersimpan.',
        ),
      );
}
