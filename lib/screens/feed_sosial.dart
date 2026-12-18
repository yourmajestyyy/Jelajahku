import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../chat.dart';
import '../comments.dart';
import '../data.dart';
import '../social.dart';
import '../theme.dart';
import '../widgets.dart';
import 'public_profile.dart';

class Post {
  final String id, uid, userName, caption;
  final String? placeName;
  final Uint8List? photo;
  Post(this.id, this.uid, this.userName, this.caption, this.placeName, this.photo);

  factory Post.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    final ph = m['photo'] as String?;
    return Post(d.id, (m['uid'] ?? '') as String, (m['userName'] ?? 'Penjelajah') as String,
        (m['caption'] ?? '') as String, m['placeName'] as String?, ph == null ? null : base64Decode(ph));
  }
}

class Posts {
  static final col = FirebaseFirestore.instance.collection('posts');

  static List<String> tags(String c) =>
      RegExp(r'#([\p{L}0-9_]+)', unicode: true).allMatches(c).map((m) => m[1]!.toLowerCase()).toSet().toList();

  static Future<void> add(String caption, Uint8List photo, String? placeName) => col.add({
        'uid': Social.me,
        'userName': appState.userName,
        'caption': caption,
        'hashtags': tags(caption),
        'placeName': placeName,
        'photo': base64Encode(photo),
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<List<Post>> load({required bool following}) async {
    if (!following) {
      final s = await col.orderBy('createdAt', descending: true).limit(30).get();
      return s.docs.map(Post.fromDoc).toList();
    }
    final ids = (await Social.user(Social.me).collection('following').get()).docs.map((d) => d.id).toList();
    final out = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (var i = 0; i < ids.length; i += 30) {
      out.addAll((await col.where('uid', whereIn: ids.skip(i).take(30).toList()).get()).docs);
    }
    out.sort((a, b) {
      final x = a.data()['createdAt'], y = b.data()['createdAt'];
      return (y is Timestamp ? y.millisecondsSinceEpoch : 0).compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
    });
    return out.map(Post.fromDoc).toList();
  }
}

class FeedList extends StatefulWidget {
  final bool following;
  const FeedList(this.following, {super.key});

  @override
  State<FeedList> createState() => _FeedListState();
}

class _FeedListState extends State<FeedList> {
  late Future<List<Post>> _f = Posts.load(following: widget.following);
  void _reload() {
    setState(() {
      _f = Posts.load(following: widget.following);
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Post>>(
        future: _f,
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done) return Center(child: CircularProgressIndicator(color: cTeal));
          final list = s.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(s.hasError
                    ? 'Gagal memuat: ${s.error}'
                    : widget.following
                        ? 'Belum ada postingan. Ikuti penjelajah dari tab Untuk Kamu.'
                        : 'Belum ada postingan. Jadilah yang pertama!'),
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
              itemBuilder: (_, i) => PostView(list[i], onDeleted: _reload),
            ),
          );
        },
      );
}

class PostView extends StatelessWidget {
  final Post p;
  final bool preview;
  final VoidCallback? onDeleted;
  const PostView(this.p, {super.key, this.preview = false, this.onDeleted});

  Widget _act(IconData i, String label, VoidCallback? f, {Color color = Colors.white}) => Column(children: [
        IconButton(onPressed: f, icon: Icon(i, color: color, size: 30)),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ]);

  Widget _caption() {
    final spans = <InlineSpan>[];
    p.caption.splitMapJoin(RegExp(r'#[\p{L}0-9_]+', unicode: true), onMatch: (m) {
      spans.add(TextSpan(text: m[0], style: TextStyle(color: cTealLight, fontWeight: FontWeight.w800)));
      return '';
    }, onNonMatch: (t) {
      spans.add(TextSpan(text: t));
      return '';
    });
    return Text.rich(TextSpan(children: spans), style: const TextStyle(color: Colors.white), maxLines: 4, overflow: TextOverflow.ellipsis);
  }

  @override
  Widget build(BuildContext context) {
    // FIX: saat pratinjau id post kosong (''), jadi jangan bikin path 'posts//likes'.
    final likes = preview
        ? null
        : FirebaseFirestore.instance.collection('posts').doc(p.id).collection('likes');
    return ColoredBox(
      color: Colors.black,
      child: Stack(children: [
        Positioned.fill(child: p.photo == null ? const SizedBox() : Image.memory(p.photo!, fit: BoxFit.contain)),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]),
            ),
          ),
        ),
        if (!preview)
          Positioned(
            right: 8,
            bottom: 90,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              StreamBuilder<QuerySnapshot>(
                stream: likes!.snapshots(),
                builder: (_, s) {
                  final docs = s.data?.docs ?? [];
                  final liked = docs.any((d) => d.id == Social.me);
                  return _act(liked ? Icons.favorite : Icons.favorite_border, '${docs.length}',
                      s.hasData ? () => Social.toggle(likes.doc(Social.me), liked) : null,
                      color: liked ? cTeal : Colors.white);
                },
              ),
              _act(Icons.chat_bubble_outline, 'Komentar',
                  () => showComments(context, postId: p.id, postOwner: p.uid)),
              StreamBuilder<bool>(
                stream: Social.exists(Social.savedRef(p.id)),
                builder: (_, s) => _act(s.data == true ? Icons.bookmark : Icons.bookmark_border, 'Simpan',
                    s.hasData ? () => Social.toggle(Social.savedRef(p.id), s.data!) : null,
                    color: s.data == true ? cTeal : Colors.white),
              ),
              _act(Icons.ios_share, 'Bagikan', () async {
                await Clipboard.setData(ClipboardData(text: '${p.caption}\n(dari ${p.userName} di Jelajahku)'));
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Teks postingan disalin')));
              }),
              if (p.uid != Social.me)
                _act(Icons.flag_outlined, 'Lapor',
                    () => askReport(context, type: 'post', targetId: p.id, targetOwner: p.uid)),
              if (p.uid == Social.me)
                _act(Icons.delete_outline, 'Hapus', () async {
                  await Posts.col.doc(p.id).delete();
                  onDeleted?.call();
                }),
            ]),
          ),
        Positioned(
          left: 16,
          right: 80,
          bottom: 24,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Flexible(child: GestureDetector(
                onTap: preview ? null : () => openProfile(context, p.uid, p.userName),
                child: Text('@${p.userName}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16), overflow: TextOverflow.ellipsis),
              )),
              const SizedBox(width: 8),
              if (!preview && p.uid != Social.me) ...[
                FollowButton(p.uid),
                IconButton(
                  tooltip: 'Kirim pesan',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => openChat(context, p.uid, p.userName),
                  icon: const Icon(Icons.mail_outline, color: Colors.white, size: 22),
                ),
              ],
            ]),
            const SizedBox(height: 6),
            _caption(),
            if (p.placeName != null) ...[
              const SizedBox(height: 6),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.place, size: 16, color: Colors.white),
                const SizedBox(width: 4),
                Flexible(child: Text(p.placeName!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class NewPostScreen extends StatefulWidget {
  const NewPostScreen({super.key});

  @override
  State<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends State<NewPostScreen> {
  final _cap = TextEditingController();
  Uint8List? _photo;
  String? _place;
  bool _busy = false;

  Future<void> _pick(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, maxWidth: 1080, imageQuality: 70);
    if (x != null) {
      final b = await x.readAsBytes();
      setState(() => _photo = b);
    }
  }

  void _toast(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _post() async {
    setState(() => _busy = true);
    try {
      await Posts.add(_cap.text.trim(), _photo!, _place).timeout(const Duration(seconds: 20));
      if (mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        _toast('Postingan terkirim');
      }
    } catch (e) {
      _toast('Gagal memposting: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _preview() {
    if (_photo == null) return _toast('Pilih foto dulu.');
    if (_photo!.length * 4 / 3 > 900000) return _toast('Foto terlalu besar, pilih foto lain.');
    final p = Post('', Social.me, appState.userName, _cap.text.trim(), _place, _photo);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => SizedBox(
        height: MediaQuery.of(c).size.height * 0.85,
        child: Stack(children: [
          PostView(p, preview: true),
          Positioned(
            left: 16,
            right: 16,
            top: 12,
            child: Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(c), child: const Text('Ubah'))),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: tealStyle(h: 44),
                  onPressed: () {
                    Navigator.pop(c);
                    _post();
                  },
                  child: const Text('Posting'),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Postingan Baru')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          GestureDetector(
            onTap: () => _pick(ImageSource.gallery),
            child: Container(
              height: 260,
              decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: cBorder)),
              child: _photo == null
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.add_photo_alternate_outlined, size: 48, color: cMuted),
                      Text('Pilih foto dari galeri', style: TextStyle(color: cMuted)),
                    ]))
                  : ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(_photo!, fit: BoxFit.cover, width: double.infinity)),
            ),
          ),
          TextButton.icon(onPressed: () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined), label: const Text('Ambil dengan kamera')),
          const SizedBox(height: 8),
          TextField(controller: _cap, maxLines: 4, maxLength: 500, decoration: inset('Tulis caption, tambahkan #hashtag')),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            isExpanded: true,
            value: _place,
            decoration: inset('Lokasi', icon: Icons.place_outlined),
            items: [
              const DropdownMenuItem(value: null, child: Text('Tanpa lokasi')),
              for (final n in appState.mine.map((e) => e.name).toSet()) DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _place = v),
          ),
          Text('Lokasi diambil dari tempat yang sudah kamu submit.', style: TextStyle(fontSize: 12, color: cMuted)),
          const SizedBox(height: 16),
          FilledButton(style: tealStyle(), onPressed: _busy ? null : _preview, child: Text(_busy ? 'Mengirim...' : 'Pratinjau')),
        ]),
      );
}
