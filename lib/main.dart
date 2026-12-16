import 'package:flutter/material.dart';
import 'theme.dart';
import 'screens/shell.dart';

void main() => runApp(const JelajahkuApp());

class JelajahkuApp extends StatelessWidget {
  const JelajahkuApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Jelajahku',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Shell(),
      );
}
