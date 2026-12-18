import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'data.dart';

class Repo {
  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('places');

  /// Feed komunitas (20 terbaru).
  static Stream<List<Place>> feed() => _col
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots()
      .map((s) => s.docs.map(Place.fromDoc).toList());

  /// Tempat milik satu user (diurutkan di klien, tanpa index tambahan).
  static Stream<List<Place>> mine(String uid) =>
      _col.where('uid', isEqualTo: uid).snapshots().map((s) {
        final l = s.docs.map(Place.fromDoc).toList();
        l.sort((a, b) => b.date.compareTo(a.date));
        return l;
      });

  static Future<void> add({
    required String uid,
    required String userName,
    required String name,
    required String note,
    required String category,
    required double lat,
    required double lng,
    required double accuracy,
    required bool verified,
    required Uint8List photo,
  }) =>
      _col.add({
        'uid': uid,
        'userName': userName,
        'name': name,
        'note': note,
        'category': category,
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'verified': verified,
        'photo': base64Encode(photo),
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<void> delete(String id) => _col.doc(id).delete();
}
