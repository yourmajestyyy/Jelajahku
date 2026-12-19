# Jelajahku — Sesi 1 (Fondasi + Splash + Onboarding + Login)

Isi zip ini disusun mengikuti struktur project, jadi cukup **salin ke root project** dan timpa file yang sama.

## File
| File | Status |
|---|---|
| `lib/theme.dart` | **menimpa** — token warna terang dari Figma, font Instrument Sans + Mulish, tombol/input radius 12 |
| `lib/brand.dart` | baru — logo, foto onboarding, kartu overlay, titik halaman |
| `lib/screens/splash.dart` | baru |
| `lib/screens/onboarding.dart` | baru (menggantikan onboarding lama di `auth.dart`) |
| `lib/screens/auth.dart` | **menimpa** — AuthGate (Splash → Onboarding → Login/Shell) + Login baru |
| `assets/images/` | folder kosong untuk aset dari Figma |

> Kalau kamu sudah mengubah `theme.dart` atau `auth.dart` setelah push terakhir, jangan langsung menimpa. Bandingkan dulu.

## Langkah pasang
1. Salin isi zip ke root project.
2. Di `pubspec.yaml`, tambahkan di bagian `flutter:`
   ```yaml
   flutter:
     uses-material-design: true
     assets:
       - assets/images/
   ```
3. Ekspor 3 gambar dari Figma ke `assets/images/` (nama file harus persis):
   | Nama file | Layer di Figma | Ekspor |
   |---|---|---|
   | `logo_jelajahku.png` | "Logo Jelajahku" di frame *Splash Screen* (node 3:74) | PNG 3x |
   | `onboarding_catat.png` | "Penjelajah mencatat lokasi" di *Onboarding 1* (node 3:45) | PNG 2x |
   | `onboarding_jelajahi.png` | "Kepulauan Raja Ampat" di *Onboarding 2* (node 3:10) | PNG 2x |

   Sebelum gambar ditaruh, aplikasi tetap jalan: logo tampil sebagai teks, foto sebagai kotak gelap.
4. (Disarankan) di `lib/main.dart`, ubah tema bawaan jadi terang, karena semua layar di Figma sesi ini versi terang:
   `isDark.value = prefs.getBool('dark') ?? true;` → `?? false;`
5. `flutter pub get` lalu jalankan.

## Perilaku
- **Splash:** progress bar jalan ±1,8 dtk. Saat pertama kali dibuka, muncul "Ketuk untuk mulai eksplorasi..." dan lanjut ke onboarding setelah diketuk (sesuai prototype Figma). Untuk pengguna lama, Splash lanjut sendiri.
- **Onboarding:** 2 halaman sesuai Figma. Titik indikator ada 2.
- **Login:** tab Masuk/Daftar. "Lupa sandi?" mengirim email reset lewat Firebase (butuh email terisi). Tombol Google/Apple baru placeholder (snackbar "segera hadir").
- Tombol utama di mode terang jadi `#D94000` dengan teks `#060606`, persis Figma. Ini berlaku ke semua layar yang memakai `tealStyle()`.

## Belum diverifikasi
Kode ini belum dijalankan lewat `flutter analyze` / `flutter run`. Kalau ada error kompilasi, kirim pesannya ke saya.
