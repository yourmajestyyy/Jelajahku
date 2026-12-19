# Changelog

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/).

## [Unreleased]
### Ditambahkan
- README baru, CHANGELOG, CI GitHub Actions, contoh `firebase_options.dart`.
- Komentar di postingan dan fitur lapor konten.
- Chat pribadi antar pengguna (daftar pesan + layar chat).
- Halaman Statistik Saya dan Peringkat Penjelajah (leaderboard).
### Diubah
- Aturan Firestore diperketat: validasi tempat (koordinat, akurasi, kategori), postingan, like, follow, chat.
- Perbaikan error `collection path must not contain "//"` pada pratinjau postingan.

## [0.3.0]
### Ditambahkan
- Desain Stitch: tema gelap navy + teal, 5 tab (Peta, Jelajah, Tambah, Beranda, Profil).
- Achievement 5 tier, XP & level, layar perayaan, halaman detail & timeline tier.
- Foto terverifikasi GPS dengan watermark.
- Anti-bohong: kamera wajib, lokasi palsu & akurasi > 150 m ditolak, waktu dari server Firestore.
- 29 kategori tempat.

### Cara pasang update dari zip (lama)
1. Salin isi zip ke folder project. **Jangan menimpa `lib/firebase_options.dart`.**
2. Hapus file lama di `lib/screens/`: `home.dart`, `map_screen.dart`, `add_place.dart`, `achievements.dart`, `profile.dart`.
3. `flutter pub get` lalu `flutter run -d windows`.
