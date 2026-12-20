import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../repo.dart';
import '../social.dart';
import '../theme.dart';
import '../widgets.dart';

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
            style: FilledButton.styleFrom(backgroundColor: on ? cBorder : cTeal),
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

  Future<void> _edit(BuildContext context, String title, String old, String field) async {
    final t = TextEditingController(text: old);
    final v = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: TextField(controller: t, maxLength: field == 'bio' ? 150 : 20),
        actions: [TextButton(onPressed: () => Navigator.pop(c, t.text.trim()), child: const Text('Simpan'))],
      ),
    );
    if (v == null || !context.mounted) return;
    final err = field == 'bio'
        ? await Social.user(uid).set({'bio': v}, SetOptions(merge: true)).then((_) => null)
        : await Social.setUsername(v);
    if (err != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name)),
        body: StreamBuilder<List<Place>>(
          stream: Repo.publicOf(uid),
          builder: (context, s) {
            final posts = s.data ?? [];
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: StreamBuilder(
                  stream: Social.user(uid).snapshots(),
                  builder: (context, d) {
                    final m = d.data?.data() ?? {};
                    final bio = (m['bio'] ?? '') as String, un = (m['username'] ?? '') as String;
                    final vis = (m['visibility'] ?? 'public') as String;
                    return Column(children: [
                      const SizedBox(height: 12),
                      CircleAvatar(
                          radius: 42,
                          backgroundColor: cTeal,
                          child: Text(initial(name), style: const TextStyle(fontSize: 32, color: Colors.white))),
                      const SizedBox(height: 8),
                      Text(un.isEmpty ? name : '@$un', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                      if (bio.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(bio)),
                      if (uid == Social.me) ...[
                        Wrap(spacing: 8, children: [
                          OutlinedButton(onPressed: () => _edit(context, 'Ubah username', un, 'username'), child: const Text('Ubah username')),
                          OutlinedButton(onPressed: () => _edit(context, 'Ubah bio', bio, 'bio'), child: const Text('Ubah bio')),
                        ]),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'public', label: Text('Publik')),
                            ButtonSegment(value: 'followers', label: Text('Pengikut')),
                            ButtonSegment(value: 'private', label: Text('Privat')),
                          ],
                          selected: {vis},
                          showSelectedIcon: false,
                          onSelectionChanged: (v) => Social.setVisibility(v.first),
                        ),
                        Text('Siapa yang boleh melihat submit tempatmu', style: TextStyle(fontSize: 11, color: cMuted)),
                      ] else
                        FollowButton(uid),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                        Text('${posts.length}\nSubmit', textAlign: TextAlign.center),
                        _count(context, 'followers', 'Pengikut'),
                        _count(context, 'following', 'Mengikuti'),
                      ]),
                      const SizedBox(height: 12),
                    ]);
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: FutureBuilder<bool>(
                  future: Social.canSee(uid),
                  builder: (_, c) => c.data == false
                      ? Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(children: [
                            Icon(Icons.lock_outline, size: 40, color: cMuted),
                            const SizedBox(height: 8),
                            Text('Submit akun ini tidak ditampilkan.', style: TextStyle(color: cMuted)),
                          ]),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              FutureBuilder<bool>(
                future: Social.canSee(uid),
                builder: (_, c) => SliverGrid.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                  children: [
                    if (c.data == true)
                      for (final p in posts)
                        p.photo == null ? ColoredBox(color: cCard) : Image.memory(p.photo!, fit: BoxFit.cover),
                  ],
                ),
              ),
            ]);
          },
        ),
      );
}
