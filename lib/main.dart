import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'app_theme.dart';
import 'api_services.dart';
import 'home_screen.dart';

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
      home: const SessionGate(),
    );
  }
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late final Future<bool> _hasPatientSession = _restoreSession();

  Future<bool> _restoreSession() async {
    try {
      if (await ApiService.getToken() == null) return false;
      final user = await ApiService.getMe();
      if (user['role'] == 'Patient') return true;
      await ApiService.clearToken();
    } catch (_) {
      try {
        await ApiService.clearToken();
      } catch (_) {
        // Show login even if platform storage is unavailable.
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasPatientSession,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data == true ? const HomeScreen() : const LoginScreen();
      },
    );
  }
}
