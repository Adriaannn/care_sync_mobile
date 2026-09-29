import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareSync',
      theme: buildAppTheme(),
      home: const LoginScreen(),
    );
  }
}