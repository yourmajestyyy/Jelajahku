import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'theme.dart';
import 'screens/auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  isDark.value = prefs.getBool('dark') ?? true;
  isDark.addListener(() => prefs.setBool('dark', isDark.value));
  runApp(const JelajahkuApp());
}

class JelajahkuApp extends StatelessWidget {
  const JelajahkuApp({super.key});

  // Warna memakai getter global, jadi seluruh pohon dibangun ulang (key) saat tema berganti.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: isDark,
        builder: (_, dark, __) => MaterialApp(
          key: ValueKey(dark),
          title: 'Jelajahku',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const AuthGate(),
        ),
      );
}
