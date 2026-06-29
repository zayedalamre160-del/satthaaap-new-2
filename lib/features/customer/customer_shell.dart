import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import 'screens/customer_map_screen.dart';
import 'screens/customer_trips_history_screen.dart';
import 'screens/customer_orders_screen.dart';
import 'screens/customer_account_screen.dart';
import '../wallet/wallet_controller.dart';
import '../../core/providers/app_settings_provider.dart';

/// Customer Shell with Bottom Navigation (4 tabs)
class CustomerShell extends ConsumerStatefulWidget {
  const CustomerShell({super.key});

  @override
  ConsumerState<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends ConsumerState<CustomerShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    CustomerMapScreen(),
    CustomerTripsHistoryScreen(),
    CustomerOrdersScreen(),
    CustomerAccountScreen(),
  ];

  void _onTabChanged(int index) {
    setState(() => _currentIndex = index);
    if (index == 3) {
      ref.read(walletControllerProvider.notifier).loadBalance();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appSettings = ref.watch(appSettingsProvider);

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.navBg,
          border: Border(
            top: BorderSide(color: AppTheme.cardBorder, width: 0.5),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabChanged,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.home, color: AppTheme.primaryBlue),
              label: appSettings.isArabic ? 'الرئيسية' : 'Home',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.local_shipping_outlined,
                color: AppTheme.textMuted,
              ),
              selectedIcon: Icon(
                Icons.local_shipping,
                color: AppTheme.primaryBlue,
              ),
              label: appSettings.isArabic ? 'السطحة' : 'Tow Truck',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.history, color: AppTheme.primaryBlue),
              label: appSettings.isArabic ? 'السجل' : 'History',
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
