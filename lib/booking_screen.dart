import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'api_services.dart';
import 'app_theme.dart';

class BookingScreen extends StatefulWidget {
  final Map<String, dynamic> doctor;
  const BookingScreen({super.key, required this.doctor});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime _selectedDate = DateTime.now();
  List<dynamic> _slots = [];
  Map<String, dynamic>? _selectedSlot;
  bool _isLoadingSlots = false;
  bool _isBooking = false;
  String? _error;
  final _reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialSlots();
  }

  Future<void> _loadInitialSlots() async {
    try {
      final serverNow = await ApiService.getSystemTime();
      if (!mounted) return;
      setState(
        () => _selectedDate = DateTime(
          serverNow.year,
          serverNow.month,
          serverNow.day,
        ),
      );
    } catch (_) {
      // Fall back to the device date if the optional time endpoint is unavailable.
    }
    if (mounted) await _loadSlots();
  }

  String get _dateKey => DateFormat('yyyy-MM-dd').format(_selectedDate);

  Future<void> _loadSlots() async {
    final requestedDate = _dateKey;
    setState(() {
      _isLoadingSlots = true;
      _selectedSlot = null;
      _error = null;
    });
    try {
      final slots = await ApiService.getSlots(
        doctorId: widget.doctor['_id'],
        date: requestedDate,
      );
      if (!mounted || requestedDate != _dateKey) return;
      setState(() => _slots = slots);
    } catch (e) {
      if (!mounted || requestedDate != _dateKey) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && requestedDate == _dateKey) {
        setState(() => _isLoadingSlots = false);
      }
    }
  }

  Future<void> _pickDate() async {
    DateTime today;
    try {
      final serverNow = await ApiService.getSystemTime();
      today = DateTime(serverNow.year, serverNow.month, serverNow.day);
    } catch (_) {
      final deviceNow = DateTime.now();
      today = DateTime(deviceNow.year, deviceNow.month, deviceNow.day);
    }
    if (!mounted) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 3650)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadSlots();
    }
  }

  Future<void> _confirmBooking() async {
    if (_selectedSlot == null) return;
    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a reason for the visit.')),
      );
      return;
    }

    setState(() => _isBooking = true);
    try {
      await ApiService.bookAppointment(
        doctorId: widget.doctor['_id'],
        date: _dateKey,
        timeSlot:
            '${_selectedSlot!['startTime']} - ${_selectedSlot!['endTime']}',
        slotId: _selectedSlot!['_id'],
        reason: _reasonController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Appointment booked!')));
      Navigator.pop(context, true); // true = signal success to refresh list
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctorName =
        'Dr. ${widget.doctor['firstName']} ${widget.doctor['lastName']}';

    return Scaffold(
      appBar: AppBar(title: Text('Book with $doctorName')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(
                DateFormat('EEEE, MMM d, yyyy').format(_selectedDate),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Available time slots',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoadingSlots
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text('Error: $_error'))
                  : _slots.isEmpty
                  ? const Center(
                      child: Text('No available slots for this date.'),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 2.2,
                          ),
                      itemCount: _slots.length,
                      itemBuilder: (context, index) {
                        final slot = _slots[index];
                        final isSelected =
                            _selectedSlot != null &&
                            _selectedSlot!['_id'] == slot['_id'];
                        return ChoiceChip(
                          label: Text(
                            '${slot['startTime']} - ${slot['endTime']}',
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.accentTeal,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedSlot = slot),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for visit',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: (_selectedSlot == null || _isBooking)
                  ? null
                  : _confirmBooking,
              child: _isBooking
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Confirm Appointment'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }
}
