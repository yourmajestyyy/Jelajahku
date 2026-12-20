import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import '../comments.dart';
import '../data.dart';
import '../posts.dart';
import '../social.dart';
import '../theme.dart';
import '../tr.dart';
import 'feed_common.dart';

/// Detail postingan + daftar komentar + kolom tulis komentar (Figma: "Post Detail & Komentar").
class PostDetailScreen extends StatefulWidget {
  final Post p;
  const PostDetailScreen(this.p, {super.key});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _c = TextEditingController();
  late final Stream<List<Comment>> _stream = Comments.stream(widget.p.id);
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await Comments.add(widget.p.id, t).timeout(const Duration(seconds: 15));
      _c.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _postBlock() {
    final p = widget.p;
    final sub = p.placeName == null || p.placeName!.isEmpty ? agoShort(p.at) : '${p.placeName} • ${agoShort(p.at)}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        InitialAvatar(p.userName),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            m.Text(p.userName, style: bodyFont(size: 15, weight: FontWeight.w600, lineHeight: 20)),
            m.Text(sub, style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      if (p.photo != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: photoAspect(p.photo),
            child: Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true),
          ),
        ),
      if (p.placeName != null && p.placeName!.isNotEmpty) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cBorder),
          ),
          child: Row(children: [
            const Icon(Icons.place, size: 16, color: cBrandOrange),
            const SizedBox(width: 4),
            Expanded(
              child: m.Text(p.placeName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodyFont(size: 12, weight: FontWeight.w600, lineHeight: 16, letterSpacing: 0.2)),
            ),
          ]),
        ),
      ],
      if (p.caption.isNotEmpty) ...[
        const SizedBox(height: 12),
        captionText(p.caption, bodyFont(lineHeight: 20)),
      ],
    ]);
  }

  Widget _comment(Comment c) {
    final canDelete = c.uid == Social.me || widget.p.uid == Social.me;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InitialAvatar(c.userName, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: m.Text(c.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bodyFont(size: 12, weight: FontWeight.w600, lineHeight: 16, letterSpacing: 0.2)),
                ),
                m.Text(agoShort(c.at), style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => canDelete
                      ? Comments.delete(widget.p.id, c.id)
                      : askReport(
                          context,
                          type: 'comment',
                          targetId: '${widget.p.id}/${c.id}',
                          targetOwner: c.uid,
                        ),
                  child: Icon(canDelete ? Icons.delete_outline : Icons.flag_outlined, size: 16, color: cMuted),
                ),
              ]),
              const SizedBox(height: 4),
              m.Text(c.text, style: bodyFont(lineHeight: 20)),
            ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
            decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
            child: Row(children: [
              Material(
                color: cCard,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.maybePop(context),
                  child: SizedBox(width: 40, height: 40, child: Icon(Icons.arrow_back, size: 20, color: cText)),
                ),
              ),
              const SizedBox(width: 8),
              Text('Postingan Eksplorasi',
                  style: headFont(size: 17, weight: FontWeight.w700, lineHeight: 22, letterSpacing: -0.1)),
            ]),
          ),
          Expanded(
            child: StreamBuilder<List<Comment>>(
              stream: _stream,
              builder: (_, s) {
                final list = s.data ?? const <Comment>[];
                return ListView(padding: const EdgeInsets.all(16), children: [
                  _postBlock(),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.only(top: 13),
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: cBorder))),
                    child: m.Text('Komentar (${list.length})',
                        style: headFont(size: 15, weight: FontWeight.w700, lineHeight: 20)),
                  ),
                  const SizedBox(height: 12),
                  if (s.hasError)
                    m.Text('Gagal memuat komentar: ${s.error}', style: bodyFont(color: cDanger))
                  else if (!s.hasData)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator(color: cBrandOrange)),
                    )
                  else if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text('Belum ada komentar. Mulai obrolan!', style: bodyFont(color: cMuted)),
                      ),
                    )
                  else
                    for (final c in list) _comment(c),
                ]);
              },
            ),
          ),
          // kolom tulis komentar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
            decoration: BoxDecoration(color: cBg, border: Border(top: BorderSide(color: cBorder))),
            child: Row(children: [
              AnimatedBuilder(
                animation: appState,
                builder: (_, __) => InitialAvatar(appState.userName, size: 32),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _c,
                  maxLength: 300,
                  onSubmitted: (_) => _send(),
                  style: bodyFont(),
                  decoration: InputDecoration(
                    hintText: tr('Tulis komentar...'),
                    hintStyle: bodyFont(color: cMuted),
                    counterText: '',
                    isDense: true,
                    filled: true,
                    fillColor: cCard,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: cBorder)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: cBorder)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: cBrandOrange)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: cBtn,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _busy ? null : _send,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: _busy
                        ? Padding(
                            padding: const EdgeInsets.all(10),
                            child: CircularProgressIndicator(strokeWidth: 2, color: cOnBtn),
                          )
                        : Icon(Icons.send, size: 18, color: cOnBtn),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
