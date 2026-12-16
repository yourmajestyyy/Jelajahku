import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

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

Category catByName(String n) => categories.firstWhere((c) => c.name == n);

class Place {
  final String name, note;
  final Category category;
  final LatLng pos;
  final DateTime date;
  const Place(this.name, this.category, this.pos, this.date, [this.note = '']);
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

class AppState extends ChangeNotifier {
  final String userName = 'Paduka';

  final List<Place> places = [
    Place('Gunung Bromo', catByName('Gunung'), const LatLng(-7.9425, 112.9530), DateTime(2026, 11, 3), 'Sunrise dari Penanjakan, dingin banget tapi worth it.'),
    Place('Pantai Kuta', catByName('Pantai'), const LatLng(-8.7184, 115.1686), DateTime(2026, 10, 21), 'Sore-sore nunggu sunset.'),
    Place('Danau Toba', catByName('Danau'), const LatLng(2.6845, 98.8756), DateTime(2026, 9, 14), 'Nyebrang ke Samosir.'),
    Place('Malioboro', catByName('Kota'), const LatLng(-7.7926, 110.3657), DateTime(2026, 8, 30), 'Gudeg dan jalan kaki sampai capek.'),
    Place('Candi Borobudur', catByName('Budaya'), const LatLng(-7.6079, 110.2038), DateTime(2026, 8, 29)),
  ];

  int get points => places.length * 10;
  int get unlocked => achievements.where((a) => a.tier(places) >= 0).length;
  int countIn(Category c) => places.where((p) => p.category == c).length;

  Category? get topCategory {
    if (places.isEmpty) return null;
    return categories.reduce((a, b) => countIn(b) > countIn(a) ? b : a);
  }

  /// Menambah tempat, mengembalikan daftar achievement yang baru terbuka.
  List<String> add(Place p) {
    final before = {for (final a in achievements) a.title: a.tier(places)};
    places.insert(0, p);
    final out = <String>[];
    for (final a in achievements) {
      final t = a.tier(places);
      if (t > before[a.title]!) out.add('${a.title} · ${tierNames[t]}');
    }
    notifyListeners();
    return out;
  }
}

final appState = AppState();
