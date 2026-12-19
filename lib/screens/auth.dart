import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';
import '../brand.dart';
import '../data.dart';
import '../theme.dart';
import '../tr.dart';
import 'onboarding.dart';
import 'shell.dart';
import 'splash.dart';

/// Alur masuk: Splash -> Onboarding (sekali) -> Login / Shell.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _sub;
  User? _user;
  bool _authReady = false;
  bool? _seen;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _sub = FirebaseAuth.instance.authStateChanges().listen((u) {
      if (u != null) {
        appState.start(u.uid);
      } else {
        appState.stop();
      }
      if (mounted) {
        setState(() {
          _user = u;
          _authReady = true;
        });
      }
    });
  }

  Future<void> _loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      _seen = p.getBool('onboarded') ?? false;
    } catch (_) {
      _seen = true;
    }
    if (mounted) setState(() {});
  }

  Future<void> _finishOnboarding() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('onboarded', true);
    } catch (_) {}
    if (mounted) setState(() => _seen = true);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _authReady && _seen != null;
    if (!_splashDone) {
      return SplashScreen(
        ready: ready,
        needsTap: _seen == false, // pertama kali: tunggu ketukan (sesuai prototype Figma)
        onContinue: () => setState(() => _splashDone = true),
      );
    }
    if (_seen == false) return OnboardingScreen(onDone: _finishOnboarding);
    return _user == null ? const LoginScreen() : const Shell();
  }
}

// ------------------------------------------------------------------ login
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false, _busy = false, _hide = true;
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String _msg(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah';
      case 'email-already-in-use':
        return 'Email sudah terdaftar, coba masuk';
      case 'weak-password':
        return 'Password minimal 6 karakter';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan, coba lagi nanti';
      default:
        return 'Gagal ($code)';
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _submit() async {
    final email = _email.text.trim(), pass = _pass.text, name = _name.text.trim();
    if (email.isEmpty || pass.isEmpty || (_register && name.isEmpty)) {
      setState(() => _err = 'Lengkapi semua kolom dulu ya');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (_register) {
        final cred = await auth.createUserWithEmailAndPassword(email: email, password: pass);
        await cred.user?.updateDisplayName(name);
        await cred.user?.reload();
        appState.refreshUser();
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: pass);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _err = _msg(e.code));
    } catch (e) {
      if (mounted) setState(() => _err = 'Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _err = 'Isi email dulu untuk reset kata sandi');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        setState(() => _err = null);
        _snack('Tautan reset kata sandi sudah dikirim');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _err = _msg(e.code));
    }
  }

  void _setMode(bool register) {
    if (_busy || _register == register) return;
    setState(() {
      _register = register;
      _err = null;
    });
  }

  Widget _label(String t) => Text(t, style: bodyFont(weight: FontWeight.w600, lineHeight: 18, letterSpacing: 0.1));

  Widget _tab(String t, bool register) {
    final sel = _register == register;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setMode(register),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? (isDark.value ? cBorder : Colors.white) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(t,
              style: bodyFont(
                  weight: FontWeight.w600, color: sel ? cText : cMuted, lineHeight: 18, letterSpacing: 0.1)),
        ),
      ),
    );
  }

  Widget _social(IconData icon, String label) => Expanded(
        child: Material(
          color: cCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: cBorder)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _snack('Masuk dengan $label segera hadir'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 18, color: cText),
                const SizedBox(width: 8),
                Text(label, style: bodyFont(weight: FontWeight.w600, lineHeight: 18, letterSpacing: 0.1)),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 48),
              child: IntrinsicHeight(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: 12),
                  const Align(alignment: Alignment.centerLeft, child: JelajahLogo(height: 32)),
                  const SizedBox(height: 16),
                  Text(_register ? 'Buat Akun Explorer' : 'Masuk ke Akun Explorer',
                      style: headFont(size: 24, lineHeight: 30, letterSpacing: -0.4)),
                  const SizedBox(height: 8),
                  Text('Catat kunjungan, kumpulkan XP, dan terhubung dengan komunitas.',
                      style: bodyFont(color: cMuted, lineHeight: 20)),
                  const SizedBox(height: 24),
                  // Tab Masuk / Daftar
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: cCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cBorder),
                    ),
                    child: Row(children: [_tab('Masuk', false), _tab('Daftar', true)]),
                  ),
                  const SizedBox(height: 24),
                  if (_register) ...[
                    _label('Nama'),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      style: bodyFont(lineHeight: 20),
                      decoration: inset('Nama panggilanmu'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _label('Email'),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    style: bodyFont(lineHeight: 20),
                    decoration: inset('Masukkan email'),
                  ),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _label('Kata Sandi'),
                    if (!_register)
                      GestureDetector(
                        onTap: _busy ? null : _forgot,
                        child: Text('Lupa sandi?',
                            style: bodyFont(size: 12, weight: FontWeight.w600, color: cLink, lineHeight: 14, letterSpacing: 0.3)),
                      ),
                  ]),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _pass,
                    obscureText: _hide,
                    onSubmitted: (_) => _submit(),
                    style: bodyFont(lineHeight: 20),
                    decoration: inset(
                      'Masukkan kata sandi',
                      suffix: IconButton(
                        icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: cMuted),
                        onPressed: () => setState(() => _hide = !_hide),
                      ),
                    ),
                  ),
                  if (_err != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_err!, style: bodyFont(weight: FontWeight.w600, color: cDanger)),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    style: tealStyle(h: 48),
                    child: _busy
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: cOnBtn))
                        : Text(_register ? 'Daftar Sekarang' : 'Masuk Sekarang',
                            style: bodyFont(weight: FontWeight.w600, color: cOnBtn, lineHeight: 18, letterSpacing: 0.1)),
                  ),
                  const SizedBox(height: 24),
                  Row(children: [
                    Expanded(child: Divider(color: cBorder, height: 1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('atau lanjutkan dengan',
                          style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1)),
                    ),
                    Expanded(child: Divider(color: cBorder, height: 1)),
                  ]),
                  const SizedBox(height: 24),
                  Row(children: [
                    _social(Icons.account_circle_outlined, 'Google'),
                    const SizedBox(width: 12),
                    _social(Icons.phone_iphone, 'Apple'),
                  ]),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Text(
                      'Dengan masuk, kamu menyetujui Ketentuan Layanan & Kebijakan Privasi Jelajahku.',
                      textAlign: TextAlign.center,
                      style: bodyFont(size: 12, color: cMuted, lineHeight: 16, letterSpacing: 0.1),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
