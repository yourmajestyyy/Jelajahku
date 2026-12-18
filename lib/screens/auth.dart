import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'shell.dart';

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
    if (!_authReady || _seen == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: cTealLight)));
    }
    if (_seen == false) return OnboardingScreen(onDone: _finishOnboarding);
    return _user == null ? const LoginScreen() : const Shell();
  }
}

// ------------------------------------------------------------- onboarding
class _Slide {
  final IconData icon;
  final String pill, title, desc;
  const _Slide(this.icon, this.pill, this.title, this.desc);
}

const _slides = [
  _Slide(Icons.my_location, 'Navigasi Presisi', 'Tandai Tempatmu',
      'Simpan setiap tempat yang pernah kamu kunjungi dan abadikan jejak petualangan di medan terbuka.'),
  _Slide(Icons.verified_user, 'Terverifikasi GPS', 'Bukti Nyata di Lokasi',
      'Foto diambil langsung lewat kamera dengan GPS aktif dan diberi watermark koordinat, jadi lokasi tidak bisa dipalsukan.'),
  _Slide(Icons.emoji_events, 'Gamifikasi', 'Raih Achievement',
      'Kumpulkan XP, buka tier Perunggu sampai Berlian, dan jadilah penjelajah teratas.'),
];

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cTeal.withAlpha(50),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.explore, color: cTealLight),
                ),
                const SizedBox(width: 10),
                const Text('Jelajahku', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const Spacer(),
                TextButton(onPressed: widget.onDone, child: const Text('Lewati')),
              ]),
            ),
            Expanded(
              child: PageView(
                controller: _pc,
                onPageChanged: (i) => setState(() => _i = i),
                children: [
                  for (final s in _slides)
                    Center(
                      child: Panel(
                        padding: const EdgeInsets.all(22),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            height: 200,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: cBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: cBorder),
                            ),
                            child: Center(
                              child: Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: cTeal.withAlpha(60),
                                  boxShadow: [BoxShadow(color: cTeal.withAlpha(90), blurRadius: 36)],
                                ),
                                child: Icon(s.icon, size: 46, color: cTealLight),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Pill(s.pill, icon: Icons.near_me),
                          const SizedBox(height: 14),
                          Text(s.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 10),
                          Text(s.desc,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 15, color: cMuted, height: 1.5)),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _i == i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _i == i ? cTealLight : cBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ]),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                if (last) {
                  widget.onDone();
                } else {
                  _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                }
              },
              style: tealStyle(),
              child: Text(last ? 'Mulai Menjelajah' : 'Lanjut'),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F2A44), cBg],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cCard,
                      border: Border.all(color: cTeal.withAlpha(120), width: 2),
                      boxShadow: [BoxShadow(color: cTeal.withAlpha(70), blurRadius: 40, spreadRadius: 2)],
                    ),
                    child: const Icon(Icons.location_on, size: 54, color: cTealLight),
                  ),
                  const SizedBox(height: 22),
                  const Text('JELAJAHKU',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 6)),
                  const SizedBox(height: 8),
                  const Text.rich(TextSpan(children: [
                    TextSpan(text: 'Jelajahi • Tandai • ', style: TextStyle(color: cMuted, fontSize: 15)),
                    TextSpan(text: 'Raih', style: TextStyle(color: cTealLight, fontSize: 15, fontWeight: FontWeight.w700)),
                  ])),
                  const SizedBox(height: 28),
                  Panel(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_register ? 'Buat Akun' : 'Masuk',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(_register ? 'Mulai kumpulkan achievement-mu' : 'Lanjutkan petualanganmu',
                          style: const TextStyle(color: cMuted)),
                      const SizedBox(height: 20),
                      if (_register) ...[
                        TextField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: inset('Nama', icon: Icons.person_outline),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: inset('Email', icon: Icons.mail_outline),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pass,
                        obscureText: _hide,
                        onSubmitted: (_) => _submit(),
                        decoration: inset(
                          'Password',
                          icon: Icons.lock_outline,
                          suffix: IconButton(
                            icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: cMuted),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                      ),
                      if (_err != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_err!, style: const TextStyle(color: cDanger, fontWeight: FontWeight.w600)),
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: tealStyle(),
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : Text(_register ? 'Daftar' : 'Masuk'),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _register = !_register;
                                    _err = null;
                                  }),
                          child: Text(
                            _register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar',
                            style: const TextStyle(color: cTealLight, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Setiap tempat dibuktikan dengan foto kamera dan lokasi GPS.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: cMuted),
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
