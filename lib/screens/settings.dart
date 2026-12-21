import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import '../data.dart';
import '../social.dart';
import '../theme.dart';
import '../tr.dart';
import 'edit_profil.dart';
import 'public_profile.dart';

/// Pengaturan: tampilan, bahasa, akun & privasi, keluar.
/// Catatan: layar ini disusun mengikuti gaya Figma lainnya; frame Settings di Figma belum sempat diperiksa.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cCard,
        title: const Text('Keluar?'),
        content: const Text('Kamu harus masuk lagi untuk melanjutkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar', style: TextStyle(color: cDanger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    nav.popUntil((r) => r.isFirst);
    await FirebaseAuth.instance.signOut();
  }

  void _language(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (c) => ListView(shrinkWrap: true, children: [
          for (final e in langNames.entries)
            ListTile(
              title: Text(e.value),
              trailing: e.key == lang.value ? const Icon(Icons.check, color: cBrandOrange) : null,
              onTap: () {
                lang.value = e.key;
                Navigator.pop(c);
              },
            ),
        ]),
      );

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(t, style: bodyFont(size: 13, weight: FontWeight.w700, color: cMuted, letterSpacing: 0.4)),
      );

  Widget _group(List<Widget> rows) => Container(
        decoration: BoxDecoration(
          color: cCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cBorder),
        ),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: cBorder),
            rows[i],
          ],
        ]),
      );

  Widget _row(IconData icon, String label, {String? value, Widget? trailing, VoidCallback? onTap, Color? color}) =>
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(children: [
            Icon(icon, size: 22, color: color ?? cText),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: bodyFont(size: 15, weight: FontWeight.w600, color: color)),
            ),
            if (value != null) Text(value, style: bodyFont(size: 13, color: cMuted)),
            if (trailing != null) trailing,
            if (trailing == null && onTap != null && color == null)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(Icons.chevron_right, size: 20, color: cMuted),
              ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        Container(
          decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: cCard, shape: BoxShape.circle),
                    child: Icon(Icons.arrow_back, size: 22, color: cText),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text('Pengaturan', style: headFont(size: 18, lineHeight: 24))),
              ]),
            ),
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
            _title('AKUN'),
            _group([
              _row(Icons.person_outline, 'Edit Profil',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilScreen()))),
              _row(Icons.lock_outline, 'Profil publik dan privasi',
                  onTap: () => openProfile(context, Social.me, appState.userName)),
              _row(Icons.mail_outline, 'Email', value: appState.email),
            ]),
            _title('TAMPILAN'),
            _group([
              ValueListenableBuilder<bool>(
                valueListenable: isDark,
                builder: (_, dark, __) => _row(
                  dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                  'Mode gelap',
                  trailing: Switch(
                    value: dark,
                    activeTrackColor: cBrandOrange,
                    onChanged: (v) => isDark.value = v,
                  ),
                  onTap: () => isDark.value = !dark,
                ),
              ),
              ValueListenableBuilder<String>(
                valueListenable: lang,
                builder: (_, l, __) =>
                    _row(Icons.language, 'Bahasa', value: langNames[l], onTap: () => _language(context)),
              ),
            ]),
            _title('LAINNYA'),
            _group([
              _row(Icons.notifications_none, 'Notifikasi',
                  onTap: () => ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Pengaturan notifikasi segera hadir')))),
              _row(Icons.info_outline, 'Tentang Jelajahku', value: 'v0.4'),
            ]),
            const SizedBox(height: 20),
            _group([_row(Icons.logout, 'Keluar', color: cDanger, onTap: () => _logout(context))]),
          ]),
        ),
      ]),
    );
  }
}
