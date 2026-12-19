# Cara memasang tombol (WIRING)

File baru sudah mandiri. Tinggal 4 tempat kecil ini yang perlu kamu tempel.
Kalau filenya ada di `lib/screens/`, import pakai `../`. Kalau di `lib/`, tanpa `../`.

## 1. Halaman Profil (`lib/screens/profile.dart`)
Tambah import di paling atas:
```dart
import '../chat.dart';
import '../leaderboard.dart';
import '../stats.dart';
```
Selipkan di dalam `ListView`/`Column` (misalnya di atas tombol keluar):
```dart
ListTile(
  leading: const Icon(Icons.bar_chart),
  title: const Text('Statistik Saya'),
  onTap: () => openStats(context),
),
ListTile(
  leading: const Icon(Icons.emoji_events),
  title: const Text('Peringkat Penjelajah'),
  onTap: () => openLeaderboard(context),
),
ListTile(
  leading: const Icon(Icons.chat_bubble_outline),
  title: const Text('Pesan'),
  onTap: () => openInbox(context),
),
```

## 2. Tab Jelajah / feed (file yang punya tab "Untuk Kamu" dan "Mengikuti")
Tambah `import '../chat.dart';` lalu di `AppBar` tambahkan:
```dart
actions: [
  IconButton(
    icon: const Icon(Icons.chat_bubble_outline),
    onPressed: () => openInbox(context),
  ),
],
```

## 3. Profil orang lain (`lib/screens/public_profile.dart`)
Tambah `import '../chat.dart';` lalu taruh dekat tombol Follow
(ganti `uid` dan `name` dengan variabel di file itu):
```dart
OutlinedButton.icon(
  onPressed: () => openChat(context, uid, name),
  icon: const Icon(Icons.mail_outline),
  label: const Text('Kirim Pesan'),
),
```

## 4. Sinkron peringkat (WAJIB biar leaderboard terisi)
Cari tempat yang memanggil `appState.start(...)` setelah login (biasanya `main.dart`
atau `shell.dart`), tambah `import 'leaderboard.dart';`, lalu tepat setelahnya:
```dart
appState.start(uid);
LeaderboardSync.start();
```
Dan di tempat logout (dekat `appState.stop()`):
```dart
LeaderboardSync.stop();
```

## Terakhir
```bash
firebase deploy --only "firestore:rules"
flutter run -d windows
```
Leaderboard baru terisi setelah tiap akun membuka app sekali (XP-nya disalin otomatis).

## Catatan
- XP di leaderboard dikirim oleh app, jadi masih bisa dicurangi orang yang mengoprek app.
  Untuk keamanan penuh nanti pakai Cloud Functions.
- Chat belum punya blokir atau batasan siapa boleh mengirim pesan.
