import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';
import 'shell.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _sub;
  User? _user;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseAuth.instance.authStateChanges().listen((u) {
      if (u != null) {
        appState.start(u.uid);
      } else {
        appState.stop();
      }
      setState(() {
        _user = u;
        _ready = true;
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: kOrange)));
    }
    return _user == null ? const LoginScreen() : const Shell();
  }
}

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

  InputDecoration _dec(String label, IconData icon, {Widget? suffix}) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
        filled: true,
        fillColor: kBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kOrange, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF7A1A), kOrange, kOrangeDark],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
                child: Column(children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [BoxShadow(blurRadius: 16, color: Colors.black26, offset: Offset(0, 6))],
                    ),
                    child: const Icon(Icons.explore, size: 46, color: kOrange),
                  ),
                  const SizedBox(height: 16),
                  const Text('Jelajahku',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
                  const SizedBox(height: 6),
                  const Text('Catat setiap tempat yang benar-benar kamu datangi',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 14)),
                ]),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: h - 260),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_register ? 'Buat akun' : 'Selamat datang kembali',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kInk)),
                    const SizedBox(height: 4),
                    Text(_register ? 'Mulai kumpulkan achievement-mu' : 'Masuk untuk lanjut menjelajah',
                        style: const TextStyle(color: Colors.black54)),
                    const SizedBox(height: 24),
                    if (_register) ...[
                      TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: _dec('Nama', Icons.person_outline)),
                      const SizedBox(height: 14),
                    ],
                    TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: _dec('Email', Icons.mail_outline)),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _pass,
                      obscureText: _hide,
                      onSubmitted: (_) => _submit(),
                      decoration: _dec('Password', Icons.lock_outline,
                          suffix: IconButton(
                            icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                            onPressed: () => setState(() => _hide = !_hide),
                          )),
                    ),
                    if (_err != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_err!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: kOrange,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _busy
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Text(_register ? 'Daftar' : 'Masuk', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: _busy ? null : () => setState(() {
                          _register = !_register;
                          _err = null;
                        }),
                        child: Text(
                          _register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar',
                          style: const TextStyle(color: kOrange, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
