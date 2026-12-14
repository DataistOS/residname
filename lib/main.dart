// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  runApp(const ResidnameApp());
}

class ResidnameApp extends StatelessWidget {
  const ResidnameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'رسیدنامه',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const MainScreen(),
    );
  }
}
