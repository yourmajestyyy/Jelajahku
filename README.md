# Jelajahku

Jurnal perjalanan bergamifikasi: submit tempat yang pernah dikunjungi, lihat di peta, buka achievement berjenjang. Tampilan ala Strava (oranye #FC4C02).

## Cara menjalankan
1. `flutter create jelajahku` (bikin folder android/ios dll)
2. Ganti isi `lib/` dan `pubspec.yaml` di project itu dengan yang ada di zip ini
3. Hapus `test/widget_test.dart` (bawaan template, nggak cocok)
4. `flutter pub get` lalu `flutter run`
5. Android release: tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` di `android/app/src/main/AndroidManifest.xml` supaya peta muncul

## Struktur
- `lib/data.dart` - model, kategori, achievement, state (data awal contoh, belum disimpan permanen)
- `lib/screens/` - Beranda, Peta Saya, Tambah Tempat, Pencapaian, Profil
- Peta: flutter_map + tile OpenStreetMap (tanpa API key; untuk produksi pakai penyedia tile sendiri)

## Langkah berikutnya
Firebase Auth + Firestore, lokasi GPS (geolocator), foto tempat, fitur sosial (follow & kudos beneran).
