import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../chat.dart';
import '../comments.dart';
import '../data.dart';
import '../posts.dart';
import '../social.dart';
import '../theme.dart';
import '../tr.dart';
import 'feed_common.dart';
import 'post_detail.dart';
import 'public_profile.dart';

export '../posts.dart';

CollectionReference<Map<String, dynamic>> _likesOf(String postId) =>
    FirebaseFirestore.instance.collection('posts').doc(postId).collection('likes');

Future<void> _copyShare(BuildContext context, Post p) async {
  await Clipboard.setData(ClipboardData(text: '${p.caption}\n(dari ${p.userName} di Jelajahku)'));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Teks postingan disalin')));
  }
}

// ============================================================ daftar kartu
class FeedList extends StatelessWidget {
  final Future<List<Post>> future;
  final bool following;
  final Future<void> Function() onRefresh;
  const FeedList({super.key, required this.future, required this.following, required this.onRefresh});

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Post>>(
        future: future,
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator(color: cBrandOrange));
          }
          final list = s.data ?? const <Post>[];
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  s.hasError
                      ? m.Text('Gagal memuat: ${s.error}', textAlign: TextAlign.center, style: bodyFont(color: cDanger))
                      : Text(
                          following
                              ? 'Belum ada postingan. Ikuti penjelajah dari tab Untuk Kamu.'
                              : 'Belum ada postingan. Jadilah yang pertama!',
                          textAlign: TextAlign.center,
                          style: bodyFont(color: cMuted, lineHeight: 20),
                        ),
                  const SizedBox(height: 8),
                  TextButton(onPressed: onRefresh, child: const Text('Muat ulang')),
                ]),
              ),
            );
          }
          return RefreshIndicator(
            color: cBrandOrange,
            onRefresh: onRefresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (_, i) => PostCard(
                list[i],
                onOpenReel: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ReelsScreen(posts: list, start: i)),
                  );
                  // postingan mungkin dihapus di penampil Reels
                  await onRefresh();
                },
                onChanged: onRefresh,
              ),
            ),
          );
        },
      );
}

class PostCard extends StatefulWidget {
  final Post p;
  final VoidCallback onOpenReel;
  final Future<void> Function() onChanged;
  const PostCard(this.p, {super.key, required this.onOpenReel, required this.onChanged});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late final double _aspect = photoAspect(widget.p.photo);
  late Future<int> _commentCount = _countComments();

  Future<int> _countComments() async {
    try {
      final s = await Comments.col(widget.p.id).count().get();
      return s.count ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _openDetail() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(widget.p)));
    if (mounted) setState(() => _commentCount = _countComments());
  }

  Widget _stat(Widget icon, String label, VoidCallback? onTap) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            icon,
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              m.Text(label, style: bodyFont(size: 12, weight: FontWeight.w600, color: cMuted, lineHeight: 16, letterSpacing: 0.2)),
            ],
          ]),
        ),
      );

  Future<void> _menu(String choice) async {
    final p = widget.p;
    if (choice == 'delete') {
      await Posts.col.doc(p.id).delete();
      await widget.onChanged();
    } else if (choice == 'report') {
      await askReport(context, type: 'post', targetId: p.id, targetOwner: p.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final mine = p.uid == Social.me;
    final hasPlace = p.placeName != null && p.placeName!.isNotEmpty;
    final sub = hasPlace ? '${p.placeName} • ${agoShort(p.at)}' : agoShort(p.at);
    final likes = _likesOf(p.id);

    return Container(
      decoration: BoxDecoration(
        color: cSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => openProfile(context, p.uid, p.userName),
                child: Row(children: [
                  InitialAvatar(p.userName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      m.Text(p.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: bodyFont(size: 15, weight: FontWeight.w600, lineHeight: 20)),
                      m.Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
                    ]),
                  ),
                ]),
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_horiz, color: cMuted),
              color: cCard,
              onSelected: _menu,
              itemBuilder: (_) => [
                if (mine) PopupMenuItem(value: 'delete', child: Text('Hapus', style: bodyFont(color: cDanger))),
                if (!mine) PopupMenuItem(value: 'report', child: Text('Laporkan', style: bodyFont())),
              ],
            ),
          ]),
        ),
        if (p.photo != null)
          GestureDetector(
            onTap: widget.onOpenReel,
            child: AspectRatio(
              aspectRatio: _aspect,
              child: Stack(fit: StackFit.expand, children: [
                Container(color: cBorder),
                Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true),
                if (hasPlace)
                  Positioned(
                    left: 12,
                    bottom: 12,
                    right: 12,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xCC121212), borderRadius: BorderRadius.circular(99)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.place, size: 14, color: cBrandOrange),
                          const SizedBox(width: 4),
                          Flexible(
                            child: m.Text(p.placeName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3)),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (p.caption.isNotEmpty) ...[
              GestureDetector(
                onTap: _openDetail,
                child: captionText(p.caption, bodyFont(lineHeight: 20), maxLines: 4),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.only(top: 9),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: cBorder))),
              child: Row(children: [
                StreamBuilder<QuerySnapshot>(
                  stream: likes.snapshots(),
                  builder: (_, s) {
                    final docs = s.data?.docs ?? const [];
                    final liked = docs.any((d) => d.id == Social.me);
                    return _stat(
                      Icon(liked ? Icons.favorite : Icons.favorite_border, size: 20, color: liked ? cBrandOrange : cMuted),
                      '${docs.length}',
                      s.hasData ? () => Social.toggle(likes.doc(Social.me), liked) : null,
                    );
                  },
                ),
                const SizedBox(width: 16),
                FutureBuilder<int>(
                  future: _commentCount,
                  builder: (_, s) => _stat(
                    Icon(Icons.chat_bubble_outline, size: 20, color: cMuted),
                    '${s.data ?? 0}',
                    _openDetail,
                  ),
                ),
                const SizedBox(width: 16),
                _stat(Icon(Icons.share_outlined, size: 20, color: cMuted), '', () => _copyShare(context, p)),
                const Spacer(),
                StreamBuilder<bool>(
                  stream: Social.exists(Social.savedRef(p.id)),
                  builder: (_, s) {
                    final saved = s.data == true;
                    return _stat(
                      Icon(saved ? Icons.bookmark : Icons.bookmark_border, size: 20, color: saved ? cBrandOrange : cMuted),
                      '',
                      s.hasData ? () => Social.toggle(Social.savedRef(p.id), saved) : null,
                    );
                  },
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ================================================================== Reels
/// Penampil layar penuh (geser vertikal) sesuai Figma "Home — Video Reels".
class ReelsScreen extends StatefulWidget {
  final List<Post> posts;
  final int start;
  const ReelsScreen({super.key, required this.posts, required this.start});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  late final PageController _pc = PageController(initialPage: widget.start);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Widget _round(IconData icon, VoidCallback onTap) => Material(
        color: const Color(0x99121212),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20, color: Colors.white)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Stack(children: [
        PageView.builder(
          controller: _pc,
          scrollDirection: Axis.vertical,
          itemCount: widget.posts.length,
          itemBuilder: (_, i) => PostView(widget.posts[i], onDeleted: () => Navigator.of(context).maybePop()),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _round(Icons.arrow_back, () => Navigator.of(context).maybePop()),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xB3121212), borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Text('Mengikuti',
                        style: bodyFont(weight: FontWeight.w600, color: kSoftGreyReels, lineHeight: 18, letterSpacing: 0.1)),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding: const EdgeInsets.only(bottom: 4),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: cBrandOrange, width: 2))),
                    child: Text('Reels',
                        style: bodyFont(weight: FontWeight.w600, color: Colors.white, lineHeight: 18, letterSpacing: 0.1)),
                  ),
                ]),
              ),
              _round(Icons.photo_camera_outlined, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const NewPostScreen()));
              }),
            ]),
          ),
        ),
      ]),
    );
  }
}

const kSoftGreyReels = Color(0xFFC7C6CA);
const _railLabels = {'Bagikan', 'Komentar', 'Simpan', 'Lapor', 'Hapus'};

class PostView extends StatelessWidget {
  final Post p;
  final bool preview;
  final VoidCallback? onDeleted;
  const PostView(this.p, {super.key, this.preview = false, this.onDeleted});

  Widget _act(Widget icon, String label, VoidCallback? f) => GestureDetector(
        onTap: f,
        behavior: HitTestBehavior.opaque,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          icon,
          const SizedBox(height: 4),
          _railLabels.contains(label)
              ? Text(label, style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3))
              : m.Text(label, style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    // Saat pratinjau id post kosong (''), jadi jangan bikin path 'posts//likes'.
    final likes = preview ? null : _likesOf(p.id);
    final hasPlace = p.placeName != null && p.placeName!.isNotEmpty;
    return ColoredBox(
      color: const Color(0xFF121212),
      child: Stack(children: [
        Positioned.fill(
          child: p.photo == null
              ? const SizedBox()
              : Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99121212), Color(0x00121212), Color(0xE6121212)],
                stops: [0, 0.5, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: SafeArea(
            top: false,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: preview ? null : () => openProfile(context, p.uid, p.userName),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          InitialAvatar(p.userName, size: 36, ring: true),
                          const SizedBox(width: 8),
                          Flexible(
                            child: m.Text('@${p.userName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: bodyFont(size: 15, weight: FontWeight.w600, color: Colors.white, lineHeight: 20)),
                          ),
                        ]),
                      ),
                    ),
                    if (!preview && p.uid != Social.me) ...[
                      const SizedBox(width: 8),
                      FollowButton(p.uid),
                      IconButton(
                        tooltip: 'Kirim pesan',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => openChat(context, p.uid, p.userName),
                        icon: const Icon(Icons.mail_outline, color: Colors.white, size: 22),
                      ),
                    ],
                  ]),
                  if (hasPlace) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xBF121212), borderRadius: BorderRadius.circular(99)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.place, size: 14, color: cBrandOrange),
                        const SizedBox(width: 4),
                        Flexible(
                          child: m.Text(p.placeName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: bodyFont(size: 12, weight: FontWeight.w600, color: Colors.white, lineHeight: 14, letterSpacing: 0.3)),
                        ),
                      ]),
                    ),
                  ],
                  if (p.caption.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    captionText(p.caption, bodyFont(color: Colors.white, lineHeight: 20), maxLines: 4, tagColor: cTealLight),
                  ],
                ]),
              ),
              if (!preview) ...[
                const SizedBox(width: 12),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: likes!.snapshots(),
                    builder: (_, s) {
                      final docs = s.data?.docs ?? const [];
                      final liked = docs.any((d) => d.id == Social.me);
                      return _act(
                        Icon(liked ? Icons.favorite : Icons.favorite_border, size: 28, color: liked ? cBrandOrange : Colors.white),
                        '${docs.length}',
                        s.hasData ? () => Social.toggle(likes.doc(Social.me), liked) : null,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _act(const Icon(Icons.chat_bubble_outline, size: 28, color: Colors.white), 'Komentar',
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(p)))),
                  const SizedBox(height: 16),
                  StreamBuilder<bool>(
                    stream: Social.exists(Social.savedRef(p.id)),
                    builder: (_, s) {
                      final saved = s.data == true;
                      return _act(
                        Icon(saved ? Icons.bookmark : Icons.bookmark_border, size: 28, color: saved ? cBrandOrange : Colors.white),
                        'Simpan',
                        s.hasData ? () => Social.toggle(Social.savedRef(p.id), saved) : null,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _act(const Icon(Icons.share_outlined, size: 28, color: Colors.white), 'Bagikan', () => _copyShare(context, p)),
                  if (p.uid != Social.me) ...[
                    const SizedBox(height: 16),
                    _act(const Icon(Icons.flag_outlined, size: 24, color: Colors.white), 'Lapor',
                        () => askReport(context, type: 'post', targetId: p.id, targetOwner: p.uid)),
                  ] else ...[
                    const SizedBox(height: 16),
                    _act(const Icon(Icons.delete_outline, size: 24, color: Colors.white), 'Hapus', () async {
                      await Posts.col.doc(p.id).delete();
                      onDeleted?.call();
                    }),
                  ],
                ]),
              ],
            ]),
          ),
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
