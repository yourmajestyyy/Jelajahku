# Jelajahku v0.3 (desain Stitch)

Tema gelap navy + teal, 5 tab (Peta, Jelajah, Tambah, Beranda, Profil), achievement 5 tier
(Perunggu, Perak, Emas, Platinum, Berlian), XP & level, foto terverifikasi GPS.

## Cara pasang update
1. Salin isi zip ke folder project. **JANGAN menimpa `lib/firebase_options.dart`** (file ini tidak ada di zip, jadi aman).
2. Hapus file lama yang sudah tidak dipakai di `lib/screens/`: `home.dart`, `map_screen.dart`, `add_place.dart`, `achievements.dart`, `profile.dart`.
3. `flutter pub get` lalu `flutter run -d windows`.

## Alur utama
- Onboarding 3 slide (sekali), login/daftar (Firebase Auth).
- Tambah Tempat: ambil foto (kamera + GPS wajib) -> isi nama, kategori (29 pilihan), catatan -> simpan.
  Watermark (nama, kategori, koordinat, akurasi, jam) dibakar ke foto saat disimpan.
- Peta Saya (peta gelap), Jelajah (komunitas), Beranda (jurnal + level), Profil (koleksi achievement).
- Achievement terbuka -> layar perayaan; tiap achievement punya halaman detail & timeline tier.

## Anti-bohong
Foto hanya dari kamera, lokasi otomatis dari GPS (tidak bisa diketik/dipilih), lokasi palsu & akurasi > 150 m ditolak,
waktu simpan dari server Firestore. Di Windows/Chrome kamera tidak ada: mode debug memakai galeri dan ditandai "Mode Uji".

## Catatan
- Peta memakai tile CARTO dark (basemap OpenStreetMap), tanpa API key. Untuk produksi pakai penyedia tile sendiri.
- Kategori lama (Kuliner, Kota, Budaya) otomatis dipetakan ke kategori baru.
