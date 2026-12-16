import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'repo.dart';

class Category {
  final String name, type;
  final IconData icon;
  final Color color;
  const Category(this.name, this.type, this.icon, this.color);
}

const categories = [
  Category('Gunung', 'Pendaki', Icons.terrain, Color(0xFF6D4C41)),
  Category('Pantai', 'Pecinta Pantai', Icons.beach_access, Color(0xFF0288D1)),
  Category('Kuliner', 'Pemburu Kuliner', Icons.restaurant, Color(0xFFE53935)),
  Category('Kota', 'Urban Explorer', Icons.location_city, Color(0xFF6A1B9A)),
  Category('Danau', 'Pengejar Danau', Icons.water, Color(0xFF00897B)),
  Category('Budaya', 'Penjelajah Budaya', Icons.account_balance, Color(0xFFF9A825)),
];

class Place {
  final String id, uid, userName, name, note;
  final Category category;
  final LatLng pos;
  final DateTime date;
  final Uint8List? photo;
  final double accuracy;
  final bool verified;

  const Place({
    required this.id,
    required this.uid,
    required this.userName,
    required this.name,
    required this.note,
    required this.category,
    required this.pos,
    required this.date,
    required this.photo,
    required this.accuracy,
    required this.verified,
  });

  factory Place.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final ts = m['createdAt'];
    final b64 = m['photo'];
    return Place(
      id: d.id,
      uid: (m['uid'] ?? '') as String,
      userName: (m['userName'] ?? 'Penjelajah') as String,
      name: (m['name'] ?? '') as String,
      note: (m['note'] ?? '') as String,
      category: categories.firstWhere((c) => c.name == m['category'], orElse: () => categories.first),
      pos: LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
      date: ts is Timestamp ? ts.toDate() : DateTime.now(),
      photo: b64 is String && b64.isNotEmpty ? base64Decode(b64) : null,
      accuracy: ((m['accuracy'] ?? 0) as num).toDouble(),
      verified: (m['verified'] ?? false) as bool,
    );
  }
}

const tierNames = ['Perunggu', 'Perak', 'Emas'];
const tierColors = [Color(0xFFCD7F32), Color(0xFF9E9E9E), Color(0xFFFFB300)];

class Achievement {
  final String title, desc;
  final IconData icon;
  final String? category;
  final List<int> needs;
  const Achievement(this.title, this.desc, this.icon, this.category, this.needs);

  int progress(List<Place> p) => category == null
      ? p.length
      : p.where((e) => e.category.name == category).length;

  /// -1 = terkunci, 0..2 = Perunggu..Emas
  int tier(List<Place> p) {
    final n = progress(p);
    var t = -1;
    for (var i = 0; i < needs.length; i++) {
      if (n >= needs[i]) t = i;
    }
    return t;
  }
}

const achievements = [
  Achievement('Penjelajah Sejati', 'Submit tempat dari kategori apa pun', Icons.explore, null, [1, 5, 15]),
  Achievement('Pemburu Puncak', 'Kunjungi gunung', Icons.terrain, 'Gunung', [1, 3, 6]),
  Achievement('Anak Pantai', 'Kunjungi pantai', Icons.beach_access, 'Pantai', [1, 3, 6]),
  Achievement('Pemburu Rasa', 'Cicipi tempat kuliner', Icons.restaurant, 'Kuliner', [1, 3, 6]),
  Achievement('Anak Kota', 'Jelajahi kota', Icons.location_city, 'Kota', [1, 3, 6]),
  Achievement('Pengejar Danau', 'Kunjungi danau', Icons.water, 'Danau', [1, 3, 6]),
  Achievement('Pelestari Budaya', 'Datangi situs budaya', Icons.account_balance, 'Budaya', [1, 3, 6]),
];

/// State milik user yang sedang login: tempat-tempat yang ia submit.
class AppState extends ChangeNotifier {
  List<Place> mine = [];
  String? error;
  StreamSubscription<List<Place>>? _sub;

  User? get user => FirebaseAuth.instance.currentUser;
  String get userName {
    final n = user?.displayName;
    if (n != null && n.trim().isNotEmpty) return n.trim();
    return user?.email?.split('@').first ?? 'Penjelajah';
  }

  String get email => user?.email ?? '';

  void start(String uid) {
    _sub?.cancel();
    _sub = Repo.mine(uid).listen((l) {
      mine = l;
      error = null;
      notifyListeners();
    }, onError: (Object e) {
      error = '$e';
      notifyListeners();
    });
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    mine = [];
    notifyListeners();
  }

  void refreshUser() => notifyListeners();

  int get points => mine.length * 10;
  int get unlocked => achievements.where((a) => a.tier(mine) >= 0).length;
  int countIn(Category c) => mine.where((p) => p.category == c).length;

  Category? get topCategory {
    if (mine.isEmpty) return null;
    return categories.reduce((a, b) => countIn(b) > countIn(a) ? b : a);
  }

  /// Achievement yang akan terbuka kalau [p] ditambahkan.
  List<String> unlockedBy(Place p) {
    final after = [p, ...mine];
    final out = <String>[];
    for (final a in achievements) {
      final t1 = a.tier(after);
      if (t1 > a.tier(mine)) out.add('${a.title} · ${tierNames[t1]}');
    }
    return out;
  }
}

final appState = AppState();
