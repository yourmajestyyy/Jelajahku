# 🧭 Jelajahku

Aplikasi untuk mencatat dan membagikan tempat yang sudah kamu jelajahi. Setiap tempat dibuktikan lewat **foto kamera + GPS**, lalu kamu dapat **XP, level, dan achievement**.

> Versi saat ini: **v0.3** (desain Stitch) · Flutter + Firebase

<!-- TODO: ganti dengan screenshot/GIF asli -->
<!-- ![Demo](docs/demo.gif) -->

## ✨ Fitur

- 🗺️ **Peta Saya**: semua tempat yang pernah kamu kunjungi di peta gelap
- 🔍 **Jelajah**: lihat tempat dari komunitas
- 📸 **Tambah Tempat**: foto kamera + GPS wajib, watermark (nama, kategori, koordinat, akurasi, jam) otomatis dibakar ke foto
- 🏠 **Beranda**: jurnal perjalanan + level
- 🏆 **Achievement 5 tier**: Perunggu, Perak, Emas, Platinum, Berlian
- 🛡️ **Anti-bohong**: foto hanya dari kamera, lokasi palsu & akurasi > 150 m ditolak, waktu simpan dari server

## 🧰 Tech Stack

| Bagian | Teknologi |
|---|---|
| Framework | Flutter (Dart) |
| Auth & Database | Firebase Auth, Cloud Firestore |
| Peta | Tile CARTO dark (basemap OpenStreetMap) |

## 🚀 Cara Menjalankan

1. Pasang [Flutter SDK](https://docs.flutter.dev/get-started/install).
2. Clone repo:
   ```bash
   git clone https://github.com/yourmajestyyy/Jelajahku.git
   cd Jelajahku
   flutter pub get
   ```
3. Buat project di [Firebase Console](https://console.firebase.google.com), aktifkan **Authentication (Email/Password)** dan **Cloud Firestore**.
4. Generate konfigurasi Firebase:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Perintah ini membuat `lib/firebase_options.dart` (file ini sengaja tidak ikut di repo).
   Contoh bentuknya ada di `lib/firebase_options.dart.example`.
5. Deploy aturan Firestore:
   ```bash
   firebase deploy --only firestore:rules
   ```
6. Jalankan:
   ```bash
   flutter run
   ```

> 💡 Di Windows/Chrome kamera tidak tersedia. Mode debug memakai galeri dan ditandai **"Mode Uji"**.

## 🗂️ Struktur Folder

```
lib/          kode utama aplikasi
android/ ios/ web/ windows/ macos/ linux/   platform target
firestore.rules   aturan keamanan database
firebase.json     konfigurasi Firebase
```

## 🛣️ Roadmap

- [x] v0.3: desain baru, achievement, anti-bohong
- [x] Penguatan keamanan (Firestore rules; App Check menyusul)
- [x] Fitur sosial (like, komentar, follow, lapor konten, chat pribadi)
- [x] Statistik pribadi dan leaderboard
- [ ] Kartu share berupa gambar
- [ ] Mode offline + rilis APK

Riwayat perubahan ada di [CHANGELOG.md](CHANGELOG.md).

## 📝 Catatan

- Tile CARTO cocok untuk pengembangan. Untuk produksi, pakai penyedia tile sendiri.
- Kategori lama (Kuliner, Kota, Budaya) otomatis dipetakan ke kategori baru.

## 📄 Lisensi

Belum ditentukan. Tambahkan file `LICENSE` (misalnya MIT) sebelum dibuka untuk kontribusi.
