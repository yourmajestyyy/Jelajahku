import 'package:cloud_firestore/cloud_firestore.dart';
import 'data.dart';

class Social {
  static final _db = FirebaseFirestore.instance;
  static String get me => appState.user!.uid;
  static DocumentReference<Map<String, dynamic>> user(String u) => _db.collection('users').doc(u);

  static Future<void> ensureProfile() =>
      user(me).set({'name': appState.userName}, SetOptions(merge: true));

  static Stream<bool> exists(DocumentReference r) => r.snapshots().map((d) => d.exists);
  static DocumentReference likeRef(String post) => _db.doc('places/$post/likes/$me');
  static DocumentReference savedRef(String post) => user(me).collection('saved').doc(post);
  static DocumentReference followRef(String u) => user(me).collection('following').doc(u);

  static Future<void> toggle(DocumentReference r, bool on) =>
      on ? r.delete() : r.set({'at': FieldValue.serverTimestamp()});

  static Future<void> follow(String u, bool on) {
    final b = _db.batch();
    final mine = followRef(u), theirs = user(u).collection('followers').doc(me);
    for (final r in [mine, theirs]) {
      on ? b.delete(r) : b.set(r, {'at': FieldValue.serverTimestamp()});
    }
    return b.commit();
  }

  /// [kind]: 'followers' atau 'following'.
  static Stream<List<String>> ids(String u, String kind) =>
      user(u).collection(kind).snapshots().map((s) => s.docs.map((d) => d.id).toList());

  static Future<List<Place>> posts({bool following = false}) async {
    final col = _db.collection('places');
    final out = <Place>[];
    if (!following) {
      final s = await col.orderBy('createdAt', descending: true).limit(30).get();
      out.addAll(s.docs.map(Place.fromDoc));
    } else {
      final ids = (await user(me).collection('following').get()).docs.map((d) => d.id).toList();
      for (var i = 0; i < ids.length; i += 30) {
        final s = await col.where('uid', whereIn: ids.skip(i).take(30).toList()).get();
        out.addAll(s.docs.map(Place.fromDoc));
      }
      out.sort((a, b) => b.date.compareTo(a.date));
    }
    return out.where((p) => p.uid != me).toList();
  }
}
