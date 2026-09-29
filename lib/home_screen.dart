import 'package:flutter/material.dart';
import 'doctor_list_screen.dart';
import 'appointments_screen.dart';
import 'api_services.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final _appointmentsKey = GlobalKey<AppointmentsScreenState>();

  late final List<Widget> _tabs = [
    const DoctorListScreen(),
    AppointmentsScreen(key: _appointmentsKey),
  ];

  final _titles = ['Book Appointment', 'My Appointments'];

  Future<void> _logout() async {
    await ApiService.clearToken();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        actions: [
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 1) {
            _appointmentsKey.currentState?.loadAppointments();
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), label: 'Book'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), label: 'Appointments'),
        ],
      ),
    );
  }
}