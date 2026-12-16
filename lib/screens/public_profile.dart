import 'package:flutter/material.dart';
import '../data.dart';
import '../repo.dart';
import '../social.dart';
import '../theme.dart';

void openProfile(BuildContext c, String uid, String name) => Navigator.push(
    c, MaterialPageRoute(builder: (_) => PublicProfile(uid: uid, name: name)));

class FollowButton extends StatelessWidget {
  final String uid;
  const FollowButton(this.uid, {super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: Social.exists(Social.followRef(uid)),
        builder: (_, s) {
          final on = s.data ?? false;
          return FilledButton(
            style: FilledButton.styleFrom(backgroundColor: on ? Colors.grey : kOrange),
            onPressed: s.hasData ? () => Social.follow(uid, on) : null,
            child: Text(on ? 'Mengikuti' : 'Ikuti'),
          );
        },
      );
}

class PublicProfile extends StatelessWidget {
  final String uid, name;
  const PublicProfile({super.key, required this.uid, required this.name});

  Widget _count(BuildContext c, String kind, String label) => StreamBuilder<List<String>>(
        stream: Social.ids(uid, kind),
        builder: (_, s) => TextButton(
          onPressed: () => showModalBottomSheet(
            context: c,
            builder: (_) => ListView(children: [
              ListTile(title: Text(label)),
              if ((s.data ?? []).isEmpty) const ListTile(title: Text('Belum ada akun')),
              for (final id in s.data ?? <String>[])
                FutureBuilder(
                  future: Social.user(id).get(),
                  builder: (ctx, d) {
                    final n = (d.data?.data()?['name'] ?? 'Penjelajah') as String;
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(n),
                      onTap: () => openProfile(ctx, id, n),
                    );
                  },
                ),
            ]),
          ),
          child: Text('${s.data?.length ?? 0}\n$label', textAlign: TextAlign.center),
        ),
      );

  Future<void> _editBio(BuildContext context, String old) async {
    final t = TextEditingController(text: old);
    final v = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ubah bio'),
        content: TextField(controller: t, maxLength: 150),
        actions: [TextButton(onPressed: () => Navigator.pop(c, t.text.trim()), child: const Text('Simpan'))],
      ),
    );
    if (v != null) await Social.user(uid).update({'bio': v});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name)),
        body: StreamBuilder<List<Place>>(
          stream: Repo.mine(uid),
          builder: (context, s) {
            final posts = s.data ?? [];
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Column(children: [
                  CircleAvatar(
                      radius: 42,
                      backgroundColor: kOrange,
                      child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                          style: const TextStyle(fontSize: 32, color: Colors.white))),
                  const SizedBox(height: 8),
                  StreamBuilder(
                    stream: Social.user(uid).snapshots(),
                    builder: (context, d) {
                      final bio = (d.data?.data()?['bio'] ?? '') as String;
                      return Column(children: [
                        if (bio.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(bio)),
                        if (uid == Social.me)
                          OutlinedButton(onPressed: () => _editBio(context, bio), child: const Text('Ubah bio'))
                        else
                          FollowButton(uid),
                      ]);
                    },
                  ),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    Text('${posts.length}\nPostingan', textAlign: TextAlign.center),
                    _count(context, 'followers', 'Pengikut'),
                    _count(context, 'following', 'Mengikuti'),
                  ]),
                  const SizedBox(height: 12),
                ]),
              ),
              SliverGrid.count(crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2, children: [
                for (final p in posts)
                  p.photo == null ? const ColoredBox(color: Colors.black12) : Image.memory(p.photo!, fit: BoxFit.cover),
              ]),
            ]);
          },
        ),
      );
}
