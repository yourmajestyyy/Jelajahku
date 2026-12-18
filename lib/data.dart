import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'repo.dart';
import 'theme.dart';

// ---------------------------------------------------------------- kategori
class CatGroup {
  final String name, short;
  final IconData icon;
  final Color color;
  late final List<PlaceCategory> items;

  CatGroup(this.name, this.short, this.icon, this.color, List<(String, IconData)> raw) {
    items = [for (final r in raw) PlaceCategory(r.$1, r.$2, this)];
  }
}

class PlaceCategory {
  final String name;
  final IconData icon;
  final CatGroup group;
  const PlaceCategory(this.name, this.icon, this.group);
}

final catGroups = <CatGroup>[
  CatGroup('Alam & Terbuka', 'Alam', Icons.landscape, cGreen, [
    ('Gunung', Icons.terrain),
    ('Pantai', Icons.beach_access),
    ('Air Terjun', Icons.water_drop),
    ('Danau', Icons.water),
    ('Hutan', Icons.park),
    ('Pulau', Icons.sailing),
    ('Gua', Icons.dark_mode),
    ('Camping', Icons.cabin),
  ]),
  CatGroup('Kuliner Petualang', 'Kuliner', Icons.restaurant, cOrange, [
    ('Kafe', Icons.local_cafe),
    ('Restoran', Icons.restaurant),
    ('Jajanan', Icons.fastfood),
    ('Toko Roti', Icons.bakery_dining),
  ]),
  CatGroup('Seni & Budaya', 'Budaya', Icons.museum, const Color(0xFF8B6FE8), [
    ('Museum', Icons.museum),
    ('Pertunjukan', Icons.theater_comedy),
    ('Ibadah', Icons.account_balance),
    ('Galeri Seni', Icons.palette),
  ]),
  CatGroup('Kota & Gaya Hidup', 'Kota', Icons.location_city, cTealLight, [
    ('Landmark', Icons.apartment),
    ('Taman Kota', Icons.nature),
    ('Pasar', Icons.storefront),
    ('Mal', Icons.shopping_bag),
    ('Titik Pandang', Icons.visibility),
    ('Rooftop', Icons.roofing),
  ]),
  CatGroup('Aktivitas & Hiburan', 'Aktivitas', Icons.celebration, const Color(0xFFF472B6), [
    ('Olahraga', Icons.fitness_center),
    ('Taman Bermain', Icons.attractions),
    ('Acara', Icons.celebration),
    ('Buku & Pustaka', Icons.menu_book),
  ]),
  CatGroup('Transit & Singgah', 'Transit', Icons.flight, const Color(0xFF60A5FA), [
    ('Bandara', Icons.flight),
    ('Stasiun', Icons.train),
    ('Hotel', Icons.hotel),
  ]),
];

final allCategories = <PlaceCategory>[for (final g in catGroups) ...g.items];

const _legacy = {'Kuliner': 'Restoran', 'Kota': 'Landmark', 'Budaya': 'Museum'};

PlaceCategory catByName(String n) {
  final name = _legacy[n] ?? n;
  return allCategories.firstWhere((c) => c.name == name, orElse: () => allCategories.first);
}

// ------------------------------------------------------------------ tempat
class Place {
  final String id, uid, userName, name, note;
  final PlaceCategory category;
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
      category: catByName((m['category'] ?? '') as String),
      pos: LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
      date: ts is Timestamp ? ts.toDate() : DateTime.now(),
      photo: b64 is String && b64.isNotEmpty ? base64Decode(b64) : null,
      accuracy: ((m['accuracy'] ?? 0) as num).toDouble(),
      verified: (m['verified'] ?? false) as bool,
    );
  }
}

Set<DateTime> _days(List<Place> ps) =>
    {for (final p in ps) DateTime(p.date.year, p.date.month, p.date.day)};

// ------------------------------------------------------------- achievement
class Achievement {
  final String title, desc, unit;
  final IconData icon;
  final List<int> needs;
  final bool Function(Place) test;
  final int Function(List<Place>)? countFn;

  Achievement(this.title, this.desc, this.unit, this.icon, this.needs, this.test, {this.countFn});

  int count(List<Place> ps) => countFn != null ? countFn!(ps) : ps.where(test).length;

  /// -1 = belum terbuka, 0..4 = Perunggu..Berlian
  int tierFor(int n) {
    var t = -1;
    for (var i = 0; i < needs.length; i++) {
      if (n >= needs[i]) t = i;
    }
    return t;
  }

  int tierOf(List<Place> ps) => tierFor(count(ps));
}

const _tiers = [1, 5, 15, 40, 100];

final achievements = <Achievement>[
  Achievement('Kolektor', 'Kunjungi dan tandai berbagai tempat di peta navigasimu.', 'tempat',
      Icons.explore, _tiers, (p) => true),
  Achievement('Pecinta Gunung', 'Jelajahi dan tandai tempat di kawasan gunung & perbukitan.', 'gunung',
      Icons.terrain, _tiers, (p) => p.category.name == 'Gunung'),
  Achievement('Pecinta Pantai', 'Tandai pesisir dan pantai eksotis saat bertualang.', 'pantai',
      Icons.beach_access, _tiers, (p) => p.category.name == 'Pantai'),
  Achievement('Pemburu Rasa', 'Cicipi dan tandai tempat kuliner petualangan.', 'tempat kuliner',
      Icons.restaurant, _tiers, (p) => p.category.group.name == 'Kuliner Petualang'),
  Achievement('Penjelajah Budaya', 'Datangi museum, galeri, dan situs budaya.', 'tempat budaya',
      Icons.museum, _tiers, (p) => p.category.group.name == 'Seni & Budaya'),
  Achievement('Anak Kota', 'Jelajahi sudut-sudut kota dan gaya hidup urban.', 'tempat kota',
      Icons.location_city, _tiers, (p) => p.category.group.name == 'Kota & Gaya Hidup'),
  Achievement('Raja Konsisten', 'Tandai tempat di hari-hari yang berbeda.', 'hari',
      Icons.local_fire_department, const [1, 3, 7, 14, 30], (p) => true,
      countFn: (ps) => _days(ps).length),
];

Achievement achievementFor(PlaceCategory c) {
  String id = 'Kolektor';
  if (c.name == 'Gunung') {
    id = 'Pecinta Gunung';
  } else if (c.name == 'Pantai') {
    id = 'Pecinta Pantai';
  } else if (c.group.name == 'Kuliner Petualang') {
    id = 'Pemburu Rasa';
  } else if (c.group.name == 'Seni & Budaya') {
    id = 'Penjelajah Budaya';
  } else if (c.group.name == 'Kota & Gaya Hidup') {
    id = 'Anak Kota';
  }
  return achievements.firstWhere((a) => a.title == id);
}

class SpecialBadge {
  final String title, desc;
  final IconData icon;
  final Color color;
  final bool Function(List<Place>) unlocked;
  SpecialBadge(this.title, this.desc, this.icon, this.color, this.unlocked);
}

final specialBadges = <SpecialBadge>[
  SpecialBadge('Langkah Pertama', 'Submit tempat pertamamu', Icons.directions_walk, cTealLight,
      (p) => p.isNotEmpty),
  SpecialBadge('Si Pagi', 'Tandai tempat sebelum jam 07.00', Icons.wb_twilight, cOrange,
      (p) => p.any((e) => e.date.hour < 7)),
  SpecialBadge('Burung Malam', 'Tandai tempat setelah jam 20.00', Icons.nightlight_round,
      const Color(0xFF8B6FE8), (p) => p.any((e) => e.date.hour >= 20)),
  SpecialBadge('Saksi Lokasi', 'Punya tempat terverifikasi GPS', Icons.verified, cGreen,
      (p) => p.any((e) => e.verified)),
  SpecialBadge('Serba Bisa', 'Tandai 5 kategori berbeda', Icons.category, cTealLight,
      (p) => p.map((e) => e.category.name).toSet().length >= 5),
  SpecialBadge('Fotografer', 'Punya 10 tempat berfoto', Icons.photo_camera, cOrange,
      (p) => p.where((e) => e.photo != null).length >= 10),
];

class Unlock {
  final Achievement a;
  final int tier, count;
  Unlock(this.a, this.tier, this.count);
}

// ------------------------------------------------------------------- state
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

  static const xpPerLevel = 250;

  int get xp {
    var x = mine.length * 50;
    for (final a in achievements) {
      final t = a.tierOf(mine);
      for (var i = 0; i <= t; i++) {
        x += tierXp[i];
      }
    }
    return x;
  }

  int get level => xp ~/ xpPerLevel + 1;
  int get xpInLevel => xp % xpPerLevel;

  String get levelTitle {
    final l = level;
    if (l < 3) return 'Pemula';
    if (l < 6) return 'Penjelajah';
    if (l < 10) return 'Penjelajah Utama';
    return 'Master Navigator';
  }

  int get badgeCount =>
      achievements.where((a) => a.tierOf(mine) >= 0).length +
      specialBadges.where((b) => b.unlocked(mine)).length;

  int get categoriesUsed => mine.map((p) => p.category.name).toSet().length;
  int get verifiedCount => mine.where((p) => p.verified).length;

  int get streak {
    final days = _days(mine);
    final n0 = DateTime.now();
    var d = DateTime(n0.year, n0.month, n0.day);
    if (!days.contains(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(d)) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// Achievement yang naik tier jika [p] ditambahkan.
  List<Unlock> unlockedBy(Place p) {
    final after = [p, ...mine];
    final out = <Unlock>[];
    for (final a in achievements) {
      final t1 = a.tierOf(after);
      if (t1 > a.tierOf(mine)) out.add(Unlock(a, t1, a.count(after)));
    }
    out.sort((x, y) => y.tier.compareTo(x.tier));
    return out;
  }
}

final appState = AppState();
