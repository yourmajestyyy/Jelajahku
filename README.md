# Jelajahku v0.2

Login (Firebase Auth) + submit tempat dengan foto kamera ber-watermark + GPS wajib aktif.

## Database
Firebase (Spark/gratis): Authentication (Email/Password) + Cloud Firestore.
Foto disimpan sebagai base64 di dokumen Firestore (tanpa Firebase Storage), sudah diperkecil & dikompres (~100-200 KB).

## Setup
1. Firebase Console: buat project, aktifkan **Authentication > Email/Password** dan **Firestore Database**.
2. Firestore > Rules: tempel isi `firestore.rules`, lalu Publish.
3. Di folder project: `dart pub global activate flutterfire_cli`, lalu `flutterfire configure`
   (pilih project + platform android/web/windows). Ini menimpa `lib/firebase_options.dart`.
4. Android: di `android/app/build.gradle(.kts)` set `minSdk = 23`; di `AndroidManifest.xml` tambahkan
   `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`.
   iOS: isi `NSCameraUsageDescription` dan `NSLocationWhenInUseUsageDescription` di Info.plist.
5. `flutter pub get` lalu `flutter run`.

## Anti-bohong (cara kerjanya)
- Foto hanya dari kamera (tanpa galeri) dan lokasi diambil otomatis dari GPS saat foto - tidak bisa dipilih manual.
- GPS mati / izin ditolak = tidak bisa submit. Lokasi palsu (mock) di Android ditolak. Akurasi > 150 m ditolak.
- Watermark (nama, tempat, koordinat, jam) dibakar ke foto. Nama/kategori dikunci setelah foto diambil.
- Waktu simpan memakai waktu server Firestore. Rules membatasi tiap user hanya bisa menulis atas namanya.
- Di Windows/Chrome kamera tidak tersedia: mode debug memakai galeri dan ditandai "Mode uji" (tidak terverifikasi).
  Untuk verifikasi asli, jalankan di HP.
