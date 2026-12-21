import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text;
import 'data.dart';
import 'screens/feed_common.dart';
import 'social.dart';
import 'theme.dart';
import 'tr.dart';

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

// ------------------------------------------------------------- util tampilan
String _two(int v) => v.toString().padLeft(2, '0');

String _hm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

const _bln = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Jam kalau hari ini, "Kemarin", atau tanggal singkat.
String _when(DateTime? d) {
  if (d == null) return '';
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff <= 0) return _hm(d);
  if (diff == 1) return 'Kemarin';
  return '${d.day} ${_bln[d.month - 1]}';
}

Widget _backBtn(BuildContext context) => GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: cCard, shape: BoxShape.circle),
        child: Icon(Icons.arrow_back, size: 22, color: cText),
      ),
    );

// ------------------------------------------------------------- daftar chat
/// Pesan (desain Figma): judul, pencarian, daftar percakapan.
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _q = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  /// Mulai chat baru lewat username.
  Future<void> _compose() async {
    final c = TextEditingController();
    final nav = Navigator.of(context);
    final msg = ScaffoldMessenger.of(context);
    final un = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cCard,
        title: const Text('Pesan baru'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: inset('Username penjelajah', icon: Icons.alternate_email),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Mulai chat')),
        ],
      ),
    );
    c.dispose();
    final n = (un ?? '').trim().toLowerCase().replaceAll('@', '');
    if (n.isEmpty) return;
    try {
      final d = await FirebaseFirestore.instance.collection('usernames').doc(n).get();
      final uid = d.data()?['uid'] as String?;
      if (uid == null || uid.isEmpty) {
        msg.showSnackBar(SnackBar(content: Text('Username @$n tidak ditemukan')));
        return;
      }
      if (uid == Social.me) {
        msg.showSnackBar(const SnackBar(content: Text('Itu username kamu sendiri')));
        return;
      }
      nav.push(MaterialPageRoute(builder: (_) => ChatScreen(uid, n)));
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text('Gagal mencari: $e')));
    }
  }

  Widget _row(ChatSummary c) {
    final mine = c.lastSender == Social.me;
    return InkWell(
      onTap: () => openChat(context, c.otherUid, c.otherName),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: cBorder))),
        child: Row(children: [
          InitialAvatar(c.otherName, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(c.otherName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: headFont(size: 16, weight: FontWeight.w700, lineHeight: 22)),
                ),
                const SizedBox(width: 8),
                Text(_when(c.at), style: bodyFont(size: 13, weight: FontWeight.w600, color: cMuted)),
              ]),
              const SizedBox(height: 2),
              Text('${mine ? 'Kamu: ' : ''}${c.lastText}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyFont(size: 14, color: cMuted)),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Container(
            decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(children: [
                  _backBtn(context),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Pesan', style: headFont(size: 20, lineHeight: 26))),
                  GestureDetector(
                    onTap: _compose,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: cCard, shape: BoxShape.circle),
                      child: Icon(Icons.edit_outlined, size: 20, color: cText),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _q,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: inset('Cari percakapan atau explorer...', icon: Icons.search),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ChatSummary>>(
              stream: Chats.inbox(),
              builder: (_, s) {
                if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
                if (!s.hasData) return const Center(child: CircularProgressIndicator(color: cBrandOrange));
                final all = s.data!;
                final list = _query.isEmpty
                    ? all
                    : all
                        .where((c) =>
                            c.otherName.toLowerCase().contains(_query) || c.lastText.toLowerCase().contains(_query))
                        .toList();
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        all.isEmpty
                            ? 'Belum ada percakapan.\nKetuk ikon pensil di kanan atas untuk mulai chat.'
                            : 'Tidak ada percakapan yang cocok.',
                        textAlign: TextAlign.center,
                        style: bodyFont(size: 14, color: cMuted),
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => _row(list[i]),
                );
              },
            ),
          ),
        ]),
      );
}

// --------------------------------------------------------------- layar chat
/// Detail percakapan. Catatan: frame Chat Detail di Figma belum sempat diperiksa;
/// tampilan mengikuti gaya layar Pesan.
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
                    backgroundColor: cCard,
                    title: const Text('Hapus pesan ini?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                      TextButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Hapus', style: TextStyle(color: cDanger)),
                      ),
                    ],
                  ),
                );
                if (ok == true) await Chats.deleteMessage(widget.otherUid, m.id);
              }
            : null,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 16),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
          decoration: BoxDecoration(
            color: mine ? cBtn : cCard,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 4),
              bottomRight: Radius.circular(mine ? 4 : 18),
            ),
            border: mine ? null : Border.all(color: cBorder),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
            Text(m.text,
                style: bodyFont(size: 14, lineHeight: 20, color: mine ? Colors.white : cText)),
            if (m.at != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(_hm(m.at!), style: bodyFont(size: 10, color: mine ? Colors.white70 : cMuted)),
              ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Container(
            decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(children: [
                  _backBtn(context),
                  const SizedBox(width: 12),
                  InitialAvatar(widget.otherName, size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(widget.otherName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: headFont(size: 17, lineHeight: 22)),
                  ),
                ]),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _stream,
              builder: (_, s) {
                if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
                if (!s.hasData) return const Center(child: CircularProgressIndicator(color: cBrandOrange));
                final list = s.data!;
                if (list.isEmpty) {
                  return Center(child: Text('Belum ada pesan. Sapa duluan! 👋', style: bodyFont(size: 14, color: cMuted)));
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
          Container(
            decoration: BoxDecoration(color: cBg, border: Border(top: BorderSide(color: cBorder))),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: TextField(
                      controller: _c,
                      maxLength: 1000,
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) => _send(),
                      decoration: inset('Tulis pesan...').copyWith(counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _busy ? null : _send,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(color: cBrandOrange, shape: BoxShape.circle),
                      child: const Icon(Icons.send_rounded, size: 22, color: Color(0xFF060606)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );
}
