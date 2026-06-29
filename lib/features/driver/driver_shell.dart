import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import 'screens/driver_map_screen.dart';
import 'screens/driver_trips_history_screen.dart';
import 'screens/driver_account_screen.dart';
import 'screens/driver_waiting_payment_screen.dart';
import 'screens/driver_orders_screen.dart';
import 'widgets/driver_request_notification.dart';
import '../../core/providers/app_settings_provider.dart';

/// Driver Shell with Bottom Navigation (4 tabs) and request notifications
class DriverShell extends ConsumerStatefulWidget {
  const DriverShell({super.key});

  @override
  ConsumerState<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends ConsumerState<DriverShell> {
  int _currentIndex = 0;
  bool _isNavigating = false;

  final List<Widget> _screens = const [
    DriverMapScreen(),
    DriverTripsHistoryScreen(),
    DriverOrdersScreen(),
    DriverAccountScreen(),
  ];

  void _navigateToTracking(String tripId) {
    if (_isNavigating) return;
    _isNavigating = true;

    debugPrint('🚗 Navigating to tracking screen for trip: $tripId');

    if (mounted) {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => DriverWaitingPaymentScreen(tripId: tripId),
            ),
          )
          .then((_) {
            _isNavigating = false;
          })
          .catchError((e) {
            debugPrint('❌ Navigation error: $e');
            _isNavigating = false;
          });
    } else {
      _isNavigating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(driverRequestsProvider);
    final appSettings = ref.watch(appSettingsProvider);

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _screens),
          requestsAsync.when(
            data: (requests) {
              if (requests.isEmpty) return const SizedBox.shrink();
              final request = requests.first;
              return Container(
                color: Colors.black54,
                child: Center(
                  child: DriverRequestNotification(
                    request: request,
                    onAccepted: (tripId) {
                      _navigateToTracking(tripId);
                    },
                    onDismiss: () {},
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, s) {
              debugPrint('❌ Driver Requests Error: $e');
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.navBg,
          border: Border(
            top: BorderSide(color: AppTheme.cardBorder, width: 0.5),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) =>
              setState(() => _currentIndex = index),
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.map_outlined, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.map, color: AppTheme.primaryBlue),
              label: appSettings.isArabic ? 'الخريطة' : 'Map',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.history, color: AppTheme.primaryBlue),
              label: appSettings.isArabic ? 'التتبع' : 'Tracking',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.receipt_long_outlined,
                color: AppTheme.textMuted,
              ),
              selectedIcon: Icon(
                Icons.receipt_long,
                color: AppTheme.primaryBlue,
              ),
              label: appSettings.isArabic ? 'الطلبات' : 'Orders',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.person, color: AppTheme.primaryBlue),
              label: appSettings.isArabic ? 'حسابي' : 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
