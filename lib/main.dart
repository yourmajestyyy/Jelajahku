import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'theme.dart';
import 'screens/auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const JelajahkuApp());
}

class JelajahkuApp extends StatelessWidget {
  const JelajahkuApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Jelajahku',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AuthGate(),
      );
}
