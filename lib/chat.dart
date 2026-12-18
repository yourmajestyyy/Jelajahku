import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'social.dart';
import 'theme.dart';

// ------------------------------------------------------------------- model
class ChatMessage {
  final String id, uid, text;
  final DateTime? at;
  ChatMessage(this.id, this.uid, this.text, this.at);

  factory ChatMessage.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final ts = m['createdAt'];
    return ChatMessage(
      d.id,
      (m['uid'] ?? '') as String,
      (m['text'] ?? '') as String,
      ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class ChatSummary {
  final String id, otherUid, otherName, lastText, lastSender;
  final DateTime? at;
  ChatSummary(this.id, this.otherUid, this.otherName, this.lastText, this.lastSender, this.at);

  factory ChatSummary.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final members = List<String>.from(m['members'] ?? const []);
    final other = members.firstWhere((u) => u != Social.me, orElse: () => '');
    final names = Map<String, dynamic>.from(m['names'] ?? const {});
    final ts = m['lastAt'];
    return ChatSummary(
      d.id,
      other,
      (names[other] ?? 'Penjelajah') as String,
      (m['lastText'] ?? '') as String,
      (m['lastSender'] ?? '') as String,
      ts is Timestamp ? ts.toDate() : null,
    );
  }
}

// ----------------------------------------------------------------- service
class Chats {
  static final _db = FirebaseFirestore.instance;

  /// ID percakapan = dua uid diurutkan, dipisah '_' (sama untuk kedua pihak).
  static String idFor(String a, String b) => a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

  static DocumentReference<Map<String, dynamic>> _doc(String id) => _db.collection('chats').doc(id);

  /// Daftar percakapan milikku (diurutkan di sisi app, jadi tidak butuh index khusus).
  static Stream<List<ChatSummary>> inbox() =>
      _db.collection('chats').where('members', arrayContains: Social.me).snapshots().map((s) {
        final l = s.docs.map(ChatSummary.fromDoc).toList();
        final now = DateTime.now();
        l.sort((a, b) => (b.at ?? now).compareTo(a.at ?? now));
        return l;
      });

  static Stream<List<ChatMessage>> messages(String otherUid) => _doc(idFor(Social.me, otherUid))
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map(ChatMessage.fromDoc).toList());

  static Future<void> send(String otherUid, String text) {
    final id = idFor(Social.me, otherUid);
    final b = _db.batch();
    b.set(
      _doc(id),
      {
        'members': id.split('_'),
        'names': {Social.me: appState.userName},
        'lastText': text.length > 100 ? text.substring(0, 100) : text,
        'lastAt': FieldValue.serverTimestamp(),
        'lastSender': Social.me,
      },
      SetOptions(merge: true),
    );
    b.set(_doc(id).collection('messages').doc(), {
      'uid': Social.me,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return b.commit();
  }

  static Future<void> deleteMessage(String otherUid, String messageId) =>
      _doc(idFor(Social.me, otherUid)).collection('messages').doc(messageId).delete();
}

// -------------------------------------------------------------- navigasi
/// Buka layar chat dengan [uid]. Dipanggil dari postingan atau profil.
void openChat(BuildContext context, String uid, String name) {
  if (uid.isEmpty || uid == Social.me) return;
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(uid, name)));
}

/// Buka daftar percakapan.
void openInbox(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChatListScreen()));
}

// ------------------------------------------------------------- daftar chat
class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Pesan')),
        body: StreamBuilder<List<ChatSummary>>(
          stream: Chats.inbox(),
          builder: (_, s) {
            if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator(color: cTeal));
            final list = s.data!;
            if (list.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Belum ada percakapan.\nTekan ikon surat di postingan seseorang untuk mulai chat.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cMuted),
                  ),
                ),
              );
            }
            return ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: cBorder),
              itemBuilder: (_, i) {
                final c = list[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cTeal,
                    child: Text(
                      c.otherName.isEmpty ? '?' : c.otherName[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                  title: Text('@${c.otherName}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    '${c.lastSender == Social.me ? 'Kamu: ' : ''}${c.lastText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => openChat(context, c.otherUid, c.otherName),
                );
              },
            );
          },
        ),
      );
}

// --------------------------------------------------------------- layar chat
class ChatScreen extends StatefulWidget {
  final String otherUid, otherName;
  const ChatScreen(this.otherUid, this.otherName, {super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _c = TextEditingController();
  late final Stream<List<ChatMessage>> _stream = Chats.messages(widget.otherUid);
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
      await Chats.send(widget.otherUid, t).timeout(const Duration(seconds: 15));
      _c.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
    }
    if (mounted) setState(() => _busy = false);
  }

  String _hm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Widget _bubble(ChatMessage m) {
    final mine = m.uid == Social.me;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: mine
            ? () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Hapus pesan ini?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                      TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
                    ],
                  ),
                );
                if (ok == true) await Chats.deleteMessage(widget.otherUid, m.id);
              }
            : null,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
          decoration: BoxDecoration(
            color: mine ? cTeal : cCard,
            borderRadius: BorderRadius.circular(16),
            border: mine ? null : Border.all(color: cBorder),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
            Text(m.text, style: TextStyle(color: mine ? Colors.white : null)),
            if (m.at != null)
              Text(_hm(m.at!), style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : cMuted)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('@${widget.otherName}')),
        body: Column(children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _stream,
              builder: (_, s) {
                if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
                if (!s.hasData) return Center(child: CircularProgressIndicator(color: cTeal));
                final list = s.data!;
                if (list.isEmpty) {
                  return Center(child: Text('Belum ada pesan. Sapa duluan! 👋', style: TextStyle(color: cMuted)));
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _bubble(list[i]),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _c,
                    maxLength: 1000,
                    minLines: 1,
                    maxLines: 4,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(hintText: 'Tulis pesan...', counterText: ''),
                  ),
                ),
                IconButton(
                  onPressed: _busy ? null : _send,
                  icon: Icon(Icons.send, color: cTeal),
                ),
              ]),
            ),
          ),
        ]),
      );
}
