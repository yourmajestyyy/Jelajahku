import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'data.dart';
import 'social.dart';

class Post {
  final String id, uid, userName, caption;
  final String? placeName;
  final Uint8List? photo;
  final DateTime? at;
  Post(this.id, this.uid, this.userName, this.caption, this.placeName, this.photo, {this.at});

  factory Post.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    final ph = m['photo'] as String?;
    final ts = m['createdAt'];
    return Post(
      d.id,
      (m['uid'] ?? '') as String,
      (m['userName'] ?? 'Penjelajah') as String,
      (m['caption'] ?? '') as String,
      m['placeName'] as String?,
      ph == null ? null : base64Decode(ph),
      at: ts is Timestamp ? ts.toDate() : null,
    );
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
