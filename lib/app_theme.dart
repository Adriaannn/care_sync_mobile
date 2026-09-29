import 'package:flutter/material.dart';

class AppColors {
  static const darkNavy = Color(0xFF0B2A3D);
  static const accentTeal = Color(0xFF14778C);
  static const lightBg = Color(0xFFF5F7FA);

  static const statusPending = Color(0xFFF59E0B);
  static const statusConfirmed = Color(0xFF14778C);
  static const statusInProgress = Color(0xFF2563EB);
  static const statusCompleted = Color(0xFF16A34A);
  static const statusCancelled = Color(0xFFE0475B);
  static const statusNoShow = Color(0xFF6B7280);

  static Color statusColor(String status) {
    switch (status) {
      case 'Confirmed':
        return statusConfirmed;
      case 'In Progress':
        return statusInProgress;
      case 'Completed':
        return statusCompleted;
      case 'Cancelled':
        return statusCancelled;
      case 'No-show':
        return statusNoShow;
      case 'Pending':
      default:
        return statusPending;
    }
  }
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.lightBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accentTeal,
      primary: AppColors.accentTeal,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkNavy,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.darkNavy,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    ),
  );
}

// Small pill widget used for appointment status — mirrors the admin table badges
class StatusPill extends StatelessWidget {
  final String status;
  const StatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}