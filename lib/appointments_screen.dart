import 'package:flutter/material.dart';
import 'api_services.dart';
import 'app_theme.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => AppointmentsScreenState();
}

class AppointmentsScreenState extends State<AppointmentsScreen> {
  List<dynamic> _appointments = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    loadAppointments();
  }

  Future<void> loadAppointments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final appointments = await ApiService.getMyAppointments();
      setState(() => _appointments = appointments);
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _cancel(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, cancel')),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await ApiService.cancelAppointment(id);
      loadAppointments();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text('Error: $_error'));
    }
    if (_appointments.isEmpty) {
      return const Center(child: Text('No appointments yet.'));
    }

    return RefreshIndicator(
      onRefresh: loadAppointments,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _appointments.length,
        itemBuilder: (context, index) {
          final appt = _appointments[index];
          final doctor = appt['doctor'];
          final doctorName = doctor != null
              ? 'Dr. ${doctor['firstName']} ${doctor['lastName']}'
              : 'Doctor';
          final status = appt['status'] ?? 'Pending';
          final canCancel = status == 'Pending' || status == 'Confirmed';

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(doctorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      StatusPill(status: status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('${appt['date']?.toString().split('T').first ?? ''} • ${appt['timeSlot'] ?? ''}'),
                  const SizedBox(height: 4),
                  Text(appt['reason'] ?? '', style: const TextStyle(color: Colors.black54)),
                  if (canCancel) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _cancel(appt['_id']),
                        style: TextButton.styleFrom(foregroundColor: AppColors.statusCancelled),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}