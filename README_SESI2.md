# Jelajahku — Sesi 2 (Tambah tempat)

Salin isi zip ini ke **root project** (setelah sesi 1 terpasang) dan timpa file yang sama.

## Alur baru
Kamera & GPS → Watermark Otomatis → Catat Kunjungan → Kunjungan Tersimpan

## File
| File | Status |
|---|---|
| `lib/screens/tambah.dart` | **menimpa**: alur 4 langkah. Logika kamera, GPS, anti lokasi palsu, watermark foto, dan simpan ke Firestore tetap yang lama |
| `lib/screens/tambah_views.dart` | baru: layar Kamera & GPS, Watermark, dan pratinjau foto di form |
| `lib/screens/tambah_saved.dart` | baru: layar Kunjungan Tersimpan |
| `lib/nav.dart` | baru: `shellTab` untuk pindah tab dari layar lain |
| `lib/screens/shell.dart` | **menimpa**: hanya menambah sinkronisasi `shellTab` |
| `lib/repo.dart` | **menimpa**: parameter `shared`, feed menyaring tempat yang tidak dibagikan, `publicOf()` |
| `lib/screens/public_profile.dart` | **menimpa**: satu baris, `Repo.mine(uid)` → `Repo.publicOf(uid)` |

> Kalau kamu sudah mengubah salah satu file di atas sejak push terakhir, bandingkan dulu sebelum menimpa.
> Butuh sesi 1 (`theme.dart`, `brand.dart`) sudah terpasang.

## Perilaku
- **Kamera & GPS:** status GPS langsung (akurasi, koordinat). Tombol rana membuka kamera sistem (`image_picker`), sama seperti sebelumnya. Latarnya polos, bukan pratinjau kamera langsung.
- **Watermark:** pratinjau stempel (lat/lon/akurasi/waktu). Nama dan kategori baru diisi di langkah berikutnya, jadi di sini tampil "Tempat baru".
- **Catat Kunjungan:** "Potensi +N XP" dihitung dari aturan XP aplikasi (50 dasar + bonus achievement yang terbuka), bukan angka tetap.
- **Bagikan ke Feed Komunitas:** sungguhan. Menulis field `shared` di dokumen `places`. Kalau dimatikan, tempat tidak muncul di Beranda, Jelajah, dan profil publik, tapi tetap ada di peta pribadimu. Tempat lama (tanpa field itu) dianggap publik.
- **Tersimpan:** level, judul, dan progres XP diambil dari data pengguna. "Lihat di Home Feed" membuka tab Beranda, "Buka My Map" membuka tab Peta. Kalau ada achievement terbuka, layar perayaan muncul di atasnya.
- Di Windows/Chrome (mode debug) foto dipilih dari galeri dan kunjungan ditandai "Mode Uji".

## Perbedaan dari Figma
- Tidak ada pratinjau kamera langsung (butuh paket `camera`, belum ada di project). Tombol flash, balik kamera, dan tab "Video Reel" tidak dibuat karena tidak ada fungsinya tanpa itu.
- Chip kategori memakai kategori asli aplikasi (Gunung, Pantai, Kafe, Museum, Landmark + "Semua Kategori"). Kategori Figma "Wisata", "Hidden Gems", dan "Sejarah" belum ada di data.
- Watermark yang dibakar ke file foto tetap berupa bar teks sederhana. Gradasi dan font di Figma hanya tampil sebagai overlay di layar.

## Catatan keamanan
Filter `shared` hanya menyaring tampilan di aplikasi. Aturan Firestore masih mengizinkan siapa pun yang login membaca koleksi `places`. Kalau butuh privasi yang ketat, aturan Firestore perlu diubah (bisa dikerjakan di sesi lain).

## Belum diverifikasi
Belum dijalankan lewat `flutter analyze` / `flutter run`. Kalau ada error kompilasi, kirim pesannya ke saya.
