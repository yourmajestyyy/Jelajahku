import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import 'package:flutter/services.dart';
import '../data.dart';
import '../social.dart';
import '../theme.dart';
import 'achievements.dart';
import 'public_profile.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const TabBar(
                labelColor: kOrange,
                indicatorColor: kOrange,
                tabs: [Tab(text: 'Untuk Kamu'), Tab(text: 'Mengikuti')]),
            actions: [
              IconButton(
                tooltip: 'Pencapaian',
                icon: const Icon(Icons.emoji_events_outlined),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => Scaffold(appBar: AppBar(), body: const AchievementScreen()))),
              ),
            ],
          ),
          body: const TabBarView(children: [_Posts(false), _Posts(true)]),
        ),
      );
}

class _Posts extends StatefulWidget {
  final bool following;
  const _Posts(this.following);

  @override
  State<_Posts> createState() => _PostsState();
}

class _PostsState extends State<_Posts> {
  late Future<List<Place>> _f = Social.posts(following: widget.following);

  void _reload() => setState(() {
        _f = Social.posts(following: widget.following);
      });

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Place>>(
        future: _f,
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: kOrange));
          }
          final list = s.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(s.hasError
                    ? 'Gagal memuat: ${s.error}'
                    : widget.following
                        ? 'Ikuti penjelajah dari tab Untuk Kamu.'
                        : 'Belum ada postingan dari pengguna lain.'),
                TextButton(onPressed: _reload, child: const Text('Muat ulang')),
              ]),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageView.builder(
              scrollDirection: Axis.vertical,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: list.length,
              itemBuilder: (_, i) => _Post(list[i]),
            ),
          );
        },
      );
}

class _Post extends StatelessWidget {
  final Place p;
  const _Post(this.p);

  Widget _toggle(dynamic ref, IconData off, IconData on, String label) => StreamBuilder<bool>(
        stream: Social.exists(ref),
        builder: (_, s) {
          final v = s.data ?? false;
          return TextButton.icon(
            onPressed: s.hasData ? () => Social.toggle(ref, v) : null,
            icon: Icon(v ? on : off, color: kOrange),
            label: Text(label, style: const TextStyle(color: Colors.white)),
          );
        },
      );

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.black,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: p.photo == null
                ? const SizedBox.expand()
                : Image.memory(p.photo!, width: double.infinity, fit: BoxFit.contain),
          ),
          ListTile(
            onTap: () => openProfile(context, p.uid, p.userName),
            leading: CircleAvatar(backgroundColor: kOrange, child: const Icon(Icons.person, color: Colors.white)),
            title: Text(p.userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            subtitle: Text('${p.name} (${p.category.name})\n${p.note}',
                maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
            trailing: FollowButton(p.uid),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _toggle(Social.likeRef(p.id), Icons.favorite_border, Icons.favorite, 'Suka'),
            _toggle(Social.savedRef(p.id), Icons.bookmark_border, Icons.bookmark, 'Simpan'),
            TextButton.icon(
              icon: const Icon(Icons.share, color: kOrange),
              label: const Text('Bagikan', style: TextStyle(color: Colors.white)),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(
                    text: '${p.name} di Jelajahku: https://maps.google.com/?q=${p.pos.latitude},${p.pos.longitude}'));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tautan lokasi disalin')));
                }
              },
            ),
          ]),
          const SizedBox(height: 28),
        ]),
      );
}
