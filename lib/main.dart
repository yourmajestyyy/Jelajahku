import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'theme.dart';
import 'tr.dart';
import 'screens/auth.dart';

/// Warna memakai getter global, jadi semua widget ditandai untuk dibangun ulang
/// tanpa dihapus dari pohon (cara resmi seperti hot reload, aman untuk mouse di desktop).
void _rebuildAll() {
  void visit(Element e) {
    e.markNeedsBuild();
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  isDark.value = prefs.getBool('dark') ?? true;
  isDark.addListener(() {
    prefs.setBool('dark', isDark.value);
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
  });
  await initTranslations(prefs);
  lang.value = prefs.getString('lang') ?? 'id';
  lang.addListener(() {
    prefs.setString('lang', lang.value);
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
  });
  runApp(const JelajahkuApp());
}

class JelajahkuApp extends StatelessWidget {
  const JelajahkuApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: lang,
        builder: (_, __, ___) => ValueListenableBuilder<bool>(
        valueListenable: isDark,
        builder: (_, __, ___) => MaterialApp(
          builder: (c, child) => Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr, child: child!),
          title: 'Jelajahku',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const AuthGate(),
        ),
      ),
      );
}
