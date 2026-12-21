import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import '../data.dart';
import '../social.dart';
import '../theme.dart';
import '../tr.dart';
import 'feed_common.dart';

/// Edit Profil (desain Figma): nama tampilan, username, bio, kota asal.
class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key});

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  final _name = TextEditingController();
  final _user = TextEditingController();
  final _bio = TextEditingController();
  final _city = TextEditingController();
  String _origUser = '';
  bool _loaded = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.text = appState.userName;
    _load();
  }

  Future<void> _load() async {
    try {
      final m = (await Social.user(Social.me).get()).data() ?? {};
      _origUser = (m['username'] ?? '') as String;
      _user.text = _origUser;
      _bio.text = (m['bio'] ?? '') as String;
      _city.text = (m['city'] ?? '') as String;
    } catch (_) {}
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _name.dispose();
    _user.dispose();
    _bio.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final nav = Navigator.of(context);
    final msg = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final name = _name.text.trim();
      final nu = _user.text.trim().replaceAll('@', '').toLowerCase();

      String? err;
      if (nu.isNotEmpty && nu != _origUser) err = await Social.setUsername(nu);
      if (err != null) {
        msg.showSnackBar(SnackBar(content: Text(err)));
        if (mounted) setState(() => _busy = false);
        return;
      }

      final data = <String, dynamic>{'bio': _bio.text.trim(), 'city': _city.text.trim()};
      if (name.isNotEmpty) data['name'] = name;
      await Social.user(Social.me).set(data, SetOptions(merge: true));

      final u = FirebaseAuth.instance.currentUser;
      if (u != null && name.isNotEmpty && name != u.displayName) {
        await u.updateDisplayName(name);
        await u.reload();
        appState.refreshUser();
      }
      msg.showSnackBar(const SnackBar(content: Text('Profil diperbarui')));
      nav.pop();
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(t, style: bodyFont(size: 14, weight: FontWeight.w700)),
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
                Expanded(child: Text('Edit Profil', style: headFont(size: 18, lineHeight: 24))),
                GestureDetector(
                  onTap: _loaded ? _save : null,
                  child: Text('Simpan', style: bodyFont(size: 15, weight: FontWeight.w700, color: cLink)),
                ),
              ]),
            ),
          ),
        ),
        Expanded(
          child: !_loaded
              ? const Center(child: CircularProgressIndicator(color: cBrandOrange))
              : ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 32), children: [
                  Center(
                    child: GestureDetector(
                      onTap: () => ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('Ubah foto profil segera hadir'))),
                      child: Column(children: [
                        Stack(clipBehavior: Clip.none, children: [
                          InitialAvatar(_name.text.isEmpty ? appState.userName : _name.text, size: 96, ring: true),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: cBrandOrange,
                                shape: BoxShape.circle,
                                border: Border.all(color: cBg, width: 3),
                              ),
                              child: const Icon(Icons.photo_camera, size: 16, color: Color(0xFF060606)),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        Text('Ubah Foto Profil',
                            style: bodyFont(size: 13, weight: FontWeight.w700, color: cLink)),
                      ]),
                    ),
                  ),
                  _label('Nama Tampilan'),
                  TextField(controller: _name, maxLength: 40, decoration: inset('Nama tampilan').copyWith(counterText: '')),
                  _label('Username'),
                  TextField(
                    controller: _user,
                    maxLength: 20,
                    decoration: inset('username', icon: Icons.alternate_email).copyWith(counterText: ''),
                  ),
                  _label('Bio Explorer'),
                  TextField(
                    controller: _bio,
                    maxLength: 150,
                    minLines: 3,
                    maxLines: 4,
                    decoration: inset('Ceritakan dirimu sebagai penjelajah'),
                  ),
                  _label('Kota Asal'),
                  TextField(controller: _city, maxLength: 60, decoration: inset('Mis. Bandar Lampung').copyWith(counterText: '')),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: tealStyle(h: 52),
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : const Text('Simpan Perubahan'),
                  ),
                ]),
        ),
      ]),
    );
  }
}
