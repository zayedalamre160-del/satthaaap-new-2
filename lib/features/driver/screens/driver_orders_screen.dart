import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/enums.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../../core/utils/extensions.dart';

/// شاشة الطلبات والأرباح للسائق - تصميم احترافي
class DriverOrdersScreen extends ConsumerStatefulWidget {
  const DriverOrdersScreen({super.key});

  @override
  ConsumerState<DriverOrdersScreen> createState() => _DriverOrdersScreenState();
}

class _DriverOrdersScreenState extends ConsumerState<DriverOrdersScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  String _selectedPeriod = 'week'; // day, week, month, all

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTrips();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadTrips();
    }
  }

  Future<void> _loadTrips() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client
          .from('trips')
          .select()
          .eq('driver_id', userId)
          .order('created_at', ascending: false);

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      return Scaffold(
        body: Center(child: Text(context.tr('غير مسجل', 'Not logged in'))),
      );
    }

    return Scaffold(
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Supabase.instance.client
            .from('trips')
            .stream(primaryKey: ['id'])
            .eq('driver_id', userId)
            .order('created_at', ascending: false)
            .limit(100),
        builder: (context, snapshot) {
          if (!snapshot.hasData && _isLoading) {
            return const Padding(
              padding: EdgeInsets.all(16.0),
              child: ShimmerList(itemCount: 5),
            );
          }

          final allTrips = snapshot.data ?? [];

          // Filter by status (client-side)
          final completedTrips = allTrips.where((t) {
            final status = t['status'];
            return [
              'completed',
              'cancelled_by_customer',
              'cancelled_by_driver',
              'rejected',
              'payment_timeout',
            ].contains(status);
          }).toList();

          // Apply time filter
          final now = DateTime.now();
          final filteredTrips = completedTrips.where((trip) {
            final createdAt = DateTime.tryParse(trip['created_at'] ?? '');
            if (createdAt == null) return false;

            switch (_selectedPeriod) {
              case 'day':
                return createdAt.isAfter(now.subtract(const Duration(days: 1)));
              case 'week':
                return createdAt.isAfter(now.subtract(const Duration(days: 7)));
              case 'month':
                return createdAt.isAfter(
                  now.subtract(const Duration(days: 30)),
                );
              default:
                return true;
            }
          }).toList();

          // Calculate earnings (only completed trips)
          final totalEarnings = filteredTrips
              .where((t) => t['status'] == 'completed')
              .fold(0.0, (sum, trip) {
                return sum + ((trip['price'] as num?)?.toDouble() ?? 0);
              });

          final averageEarning = filteredTrips.isEmpty
              ? 0.0
              : totalEarnings / filteredTrips.length;

          return CustomScrollView(
            slivers: [
              // Header مع الأرباح
              SliverAppBar(
                expandedHeight: 280,
                floating: false,
                pinned: true,
                automaticallyImplyLeading: false,
                backgroundColor: AppTheme.primaryBlue,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.primaryBlue,
                          AppTheme.primaryBlue.withValues(alpha: 0.8),
                          AppTheme.successGreen,
                        ],
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.tr('أرباحي', 'My Earnings'),
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                // Refresh button removed
                              ],
                            ),
                            const SizedBox(height: 20),

                            // بطاقة الأرباح الرئيسية
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            context.tr(
                                              'إجمالي الأرباح',
                                              'Total Earnings',
                                            ),
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.8,
                                              ),
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '${totalEarnings.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 36,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.2,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.account_balance_wallet,
                                          color: Colors.white,
                                          size: 32,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    children: [
                                      _StatCard(
                                        label: context.tr(
                                          'عدد الرحلات',
                                          'Total Trips',
                                        ),
                                        value: '${filteredTrips.length}',
                                        icon: Icons.local_shipping,
                                      ),
                                      const SizedBox(width: 16),
                                      _StatCard(
                                        label: context.tr(
                                          'متوسط الربح',
                                          'Avg Earning',
                                        ),
                                        value:
                                            '${averageEarning.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}',
                                        icon: Icons.trending_up,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // فلتر الفترة
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _PeriodChip(
                          label: context.tr('اليوم', 'Today'),
                          isSelected: _selectedPeriod == 'day',
                          onTap: () => setState(() => _selectedPeriod = 'day'),
                        ),
                        _PeriodChip(
                          label: context.tr('هذا الأسبوع', 'This Week'),
                          isSelected: _selectedPeriod == 'week',
                          onTap: () => setState(() => _selectedPeriod = 'week'),
                        ),
                        _PeriodChip(
                          label: context.tr('هذا الشهر', 'This Month'),
                          isSelected: _selectedPeriod == 'month',
                          onTap: () =>
                              setState(() => _selectedPeriod = 'month'),
                        ),
                        _PeriodChip(
                          label: context.tr('الكل', 'All'),
                          isSelected: _selectedPeriod == 'all',
                          onTap: () => setState(() => _selectedPeriod = 'all'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // قائمة الرحلات
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.tr('سجل الرحلات', 'Trips History'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${filteredTrips.length} ${context.tr('رحلة', 'Trips')}',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ),

              if (filteredTrips.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 80,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.tr(
                            'لا توجد رحلات في هذه الفترة',
                            'No trips in this period',
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final trip = filteredTrips[index];
                    return _OrderCard(trip: trip);
                  }, childCount: filteredTrips.length),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.darkBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.textMuted,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> trip;

  const _OrderCard({required this.trip});

  @override
  Widget build(BuildContext context) {
    final status = TripStatus.fromString(trip['status'] ?? 'pending');
    final price = (trip['price'] as num?)?.toDouble() ?? 0;
    final createdAt = DateTime.tryParse(trip['created_at'] ?? '');
    final dateStr = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
        : '';
    final timeStr = createdAt != null
        ? '${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}'
        : '';
    final carType = trip['car_type'] ?? context.tr('غير محدد', 'Not specified');
    final isCompleted = status == TripStatus.completed;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: _getStatusColor(status).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_getStatusIcon(status), color: _getStatusColor(status)),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${isCompleted ? '+' : ''}${price.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isCompleted ? AppTheme.successGreen : AppTheme.textMuted,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status.getName(context),
                style: TextStyle(
                  color: _getStatusColor(status),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(
                  '$dateStr  $timeStr',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.directions_car, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(carType, style: TextStyle(color: AppTheme.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(TripStatus status) {
    if (status == TripStatus.completed) return AppTheme.successGreen;
    if (status == TripStatus.cancelledByCustomer ||
        status == TripStatus.cancelledByDriver ||
        status == TripStatus.rejected ||
        status == TripStatus.paymentTimeout) {
      return AppTheme.errorRed;
    }
    return AppTheme.textMuted;
  }

  IconData _getStatusIcon(TripStatus status) {
    if (status == TripStatus.completed) return Icons.check_circle;
    return Icons.cancel;
  }
}
