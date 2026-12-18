import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'social.dart';
import 'theme.dart';
import 'widgets.dart';

// ---------------------------------------------------------------- komentar
class Comment {
  final String id, uid, userName, text;
  final DateTime? at;
  Comment(this.id, this.uid, this.userName, this.text, this.at);

  factory Comment.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final ts = m['createdAt'];
    return Comment(
      d.id,
      (m['uid'] ?? '') as String,
      (m['userName'] ?? 'Penjelajah') as String,
      (m['text'] ?? '') as String,
      ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class Comments {
  static CollectionReference<Map<String, dynamic>> col(String postId) =>
      FirebaseFirestore.instance.collection('posts').doc(postId).collection('comments');

  static Stream<List<Comment>> stream(String postId) =>
      col(postId).orderBy('createdAt').limit(200).snapshots().map((s) => s.docs.map(Comment.fromDoc).toList());

  static Future<void> add(String postId, String text) => col(postId).add({
        'uid': Social.me,
        'userName': appState.userName,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<void> delete(String postId, String id) => col(postId).doc(id).delete();
}

// ------------------------------------------------------------------- lapor
class Reports {
  static const reasons = ['Spam', 'Konten tidak pantas', 'Pelecehan', 'Informasi palsu', 'Lainnya'];

  /// [type]: 'post' atau 'comment'. Untuk komentar, [targetId] = 'postId/commentId'.
  static Future<void> send({
    required String type,
    required String targetId,
    required String targetOwner,
    required String reason,
  }) =>
      FirebaseFirestore.instance.collection('reports').add({
        'reporterUid': Social.me,
        'type': type,
        'targetId': targetId,
        'targetOwner': targetOwner,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
}

Future<void> askReport(
  BuildContext context, {
  required String type,
  required String targetId,
  required String targetOwner,
}) async {
  final reason = await showDialog<String>(
    context: context,
    builder: (c) => SimpleDialog(
      title: const Text('Laporkan karena...'),
      children: [
        for (final r in Reports.reasons)
          SimpleDialogOption(onPressed: () => Navigator.pop(c, r), child: Text(r)),
      ],
    ),
  );
  if (reason == null) return;
  String msg;
  try {
    await Reports.send(type: type, targetId: targetId, targetOwner: targetOwner, reason: reason)
        .timeout(const Duration(seconds: 15));
    msg = 'Laporan terkirim. Terima kasih!';
  } catch (e) {
    msg = 'Gagal melapor: $e';
  }
  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

// ------------------------------------------------------------ sheet komentar
void showComments(BuildContext context, {required String postId, required String postOwner}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: cCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _CommentsSheet(postId, postOwner),
  );
}

class _CommentsSheet extends StatefulWidget {
  final String postId, postOwner;
  const _CommentsSheet(this.postId, this.postOwner);

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _c = TextEditingController();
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
      await Comments.add(widget.postId, t).timeout(const Duration(seconds: 15));
      _c.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _tile(Comment c) {
    final canDelete = c.uid == Social.me || widget.postOwner == Social.me;
    return ListTile(
      dense: true,
      title: Text('@${c.userName}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      subtitle: Text(c.text),
      trailing: canDelete
          ? IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => Comments.delete(widget.postId, c.id),
            )
          : IconButton(
              icon: const Icon(Icons.flag_outlined, size: 20),
              onPressed: () => askReport(
                context,
                type: 'comment',
                targetId: '${widget.postId}/${c.id}',
                targetOwner: c.uid,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          const SizedBox(height: 12),
          const Text('Komentar', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const Divider(height: 24),
          Expanded(
            child: StreamBuilder<List<Comment>>(
              stream: Comments.stream(widget.postId),
              builder: (_, s) {
                if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
                if (!s.hasData) return Center(child: CircularProgressIndicator(color: cTeal));
                final list = s.data!;
                if (list.isEmpty) {
                  return Center(child: Text('Belum ada komentar. Mulai obrolan!', style: TextStyle(color: cMuted)));
                }
                return ListView.builder(itemCount: list.length, itemBuilder: (_, i) => _tile(list[i]));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _c,
                  maxLength: 300,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(hintText: 'Tulis komentar...', counterText: ''),
                ),
              ),
              IconButton(
                onPressed: _busy ? null : _send,
                icon: Icon(Icons.send, color: cTeal),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
