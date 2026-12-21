import 'package:flutter/foundation.dart';

/// Tab aktif di Shell (0 Aktivitas, 1 Jelajah, 2 Beranda, 3 Profil).
/// Layar lain bisa mengubah nilainya untuk pindah tab, misalnya dari layar "Kunjungan Tersimpan".
final ValueNotifier<int> shellTab = ValueNotifier<int>(2);
