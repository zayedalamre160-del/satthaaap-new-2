import 'package:flutter/material.dart';
import 'screens/admin_dashboard_screen.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) {
    // Basic shell structure: For MVP, we can just return the dashboard directly.
    // If you need bottom navigation for admin later, handle it here.
    return const AdminDashboardScreen();
  }
}
