import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/enums.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../../core/utils/extensions.dart';
import 'customer_tracking_screen.dart';
import 'waiting_approval_screen.dart';

/// شاشة سجل الرحلات للعميل - قسم التتبع مع tabs
class CustomerTripsHistoryScreen extends ConsumerStatefulWidget {
  const CustomerTripsHistoryScreen({super.key});

  @override
  ConsumerState<CustomerTripsHistoryScreen> createState() =>
      _CustomerTripsHistoryScreenState();
}

class _CustomerTripsHistoryScreenState
    extends ConsumerState<CustomerTripsHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _allTrips = [];
  bool _isLoading = true;
  dynamic _tripsSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTrips();
    _setupRealtimeListener();
  }

  void _setupRealtimeListener() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    // الاستماع لتغييرات الرحلات في الوقت الفعلي
    _tripsSubscription = Supabase.instance.client
        .from('trips')
        .stream(primaryKey: ['id'])
        .eq('customer_id', userId)
        .listen((data) {
          if (mounted) {
            setState(() {
              _allTrips = List<Map<String, dynamic>>.from(data);
              // ترتيب حسب التاريخ
              _allTrips.sort((a, b) {
                final aDate =
                    DateTime.tryParse(a['created_at'] ?? '') ?? DateTime(2000);
                final bDate =
                    DateTime.tryParse(b['created_at'] ?? '') ?? DateTime(2000);
                return bDate.compareTo(aDate);
              });
            });
          }
        });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tripsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadTrips() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('trips')
          .select()
          .eq('customer_id', userId)
          .order('created_at', ascending: false);

      setState(() {
        _allTrips = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // فلترة الرحلات حسب النوع
  List<Map<String, dynamic>> get _ongoingTrips =>
      _allTrips.where((t) => _isOngoing(t['status'])).toList();

  List<Map<String, dynamic>> get _pendingTrips =>
      _allTrips.where((t) => _isPending(t['status'])).toList();

  bool _isOngoing(String? status) {
    return [
      'paid',
      'en_route_pickup',
      'arrived_pickup',
      'lifted',
      'lifted_confirmed',
      'en_route_dropoff',
      'arrived_dropoff',
      'vehicle_dropped',
    ].contains(status);
  }

  bool _isPending(String? status) {
    return ['pending', 'accepted'].contains(status);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('رحلاتي', 'My Trips')),
        automaticallyImplyLeading: false,
        actions: [
          // Refresh button removed
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppTheme.primaryColor,
          tabs: [
            Tab(
              icon: Badge(
                label: Text('${_ongoingTrips.length}'),
                isLabelVisible: _ongoingTrips.isNotEmpty,
                child: const Icon(Icons.play_arrow),
              ),
              text: context.tr('جارية', 'Ongoing'),
            ),
            Tab(
              icon: Badge(
                label: Text('${_pendingTrips.length}'),
                isLabelVisible: _pendingTrips.isNotEmpty,
                backgroundColor: Colors.orange,
                child: const Icon(Icons.hourglass_empty),
              ),
              text: context.tr('معلقة', 'Pending'),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: ShimmerList(itemCount: 4),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTripsList(
                  _ongoingTrips,
                  context.tr('لا توجد رحلات جارية', 'No ongoing trips'),
                  Icons.play_arrow,
                  Colors.teal,
                ),
                _buildTripsList(
                  _pendingTrips,
                  context.tr('لا توجد رحلات معلقة', 'No pending trips'),
                  Icons.hourglass_empty,
                  Colors.orange,
                ),
              ],
            ),
    );
  }

  Widget _buildTripsList(
    List<Map<String, dynamic>> trips,
    String emptyMessage,
    IconData icon,
    Color color,
  ) {
    if (trips.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: color.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTrips,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: trips.length,
        itemBuilder: (context, index) {
          return _buildTripCard(trips[index]);
        },
      ),
    );
  }

  Widget _buildTripCard(Map<String, dynamic> trip) {
    final status = TripStatus.fromString(trip['status'] ?? 'pending');
    final price = (trip['price'] as num?)?.toDouble() ?? 0;
    final createdAt = DateTime.tryParse(trip['created_at'] ?? '');
    final dateStr = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year} - ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}'
        : '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () => _openTrip(trip),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _getStatusColor(status).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _getStatusIcon(status),
                          color: _getStatusColor(status),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${price.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dateStr,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.getName(context),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(status),
                      ),
                    ),
                  ),
                ],
              ),

              // Action Button
              if (_shouldShowAction(status))
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 16),
                  child: ElevatedButton.icon(
                    onPressed: () => _openTrip(trip),
                    icon: Icon(_getActionIcon(status)),
                    label: Text(_getActionText(status, context)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _getStatusColor(status),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _shouldShowAction(TripStatus status) {
    return status.isOngoing ||
        status.isPendingPayment ||
        status == TripStatus.pending;
  }

  IconData _getActionIcon(TripStatus status) {
    switch (status) {
      case TripStatus.pending:
        return Icons.visibility;
      case TripStatus.accepted:
        return Icons.payment;
      default:
        return Icons.gps_fixed;
    }
  }

  String _getActionText(TripStatus status, BuildContext context) {
    switch (status) {
      case TripStatus.pending:
        return context.tr('متابعة الطلب', 'Track Order');
      case TripStatus.accepted:
        return context.tr('إكمال الدفع', 'Complete Payment');
      default:
        return context.tr('تتبع الرحلة', 'Track Trip');
    }
  }

  IconData _getStatusIcon(TripStatus status) {
    switch (status) {
      case TripStatus.pending:
        return Icons.hourglass_empty;
      case TripStatus.accepted:
        return Icons.payment;
      case TripStatus.paid:
      case TripStatus.enRoutePickup:
      case TripStatus.arrivedPickup:
      case TripStatus.lifted:
      case TripStatus.liftedConfirmed:
      case TripStatus.enRouteDropoff:
      case TripStatus.arrivedDropoff:
      case TripStatus.vehicleDropped:
        return Icons.local_shipping;
      case TripStatus.completed:
        return Icons.check_circle;
      default:
        return Icons.cancel;
    }
  }

  void _openTrip(Map<String, dynamic> trip) {
    final tripId = trip['id'] as String;
    final status = TripStatus.fromString(trip['status'] ?? 'pending');
    final driverName =
        trip['driver_name'] as String? ?? context.tr('السائق', 'Driver');

    Widget screen;

    switch (status) {
      case TripStatus.pending:
        screen = WaitingApprovalScreen(tripId: tripId, driverName: driverName);
        break;
      case TripStatus.accepted:
        screen = PaymentScreen(
          tripId: tripId,
          price: (trip['price'] as num?)?.toDouble() ?? 0,
        );
        break;
      case TripStatus.paid:
      case TripStatus.enRoutePickup:
      case TripStatus.arrivedPickup:
      case TripStatus.lifted:
      case TripStatus.liftedConfirmed:
      case TripStatus.enRouteDropoff:
      case TripStatus.arrivedDropoff:
      case TripStatus.vehicleDropped:
        screen = CustomerTripTrackingScreen(tripId: tripId);
        break;
      default:
        // للرحلات المنتهية أو الملغية - عرض تفاصيل فقط
        _showTripDetails(trip);
        return;
    }

    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _showTripDetails(Map<String, dynamic> trip) {
    final status = TripStatus.fromString(trip['status'] ?? 'pending');
    final price = (trip['price'] as num?)?.toDouble() ?? 0;
    final createdAt = DateTime.tryParse(trip['created_at'] ?? '');
    final dateStr = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
        : '';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Icon(
              _getStatusIcon(status),
              size: 64,
              color: _getStatusColor(status),
            ),
            const SizedBox(height: 16),
            Text(
              status.getName(context),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _getStatusColor(status),
              ),
            ),
            const SizedBox(height: 24),
            _detailRow(
              context.tr('السعر', 'Price'),
              '${price.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}',
            ),
            _detailRow(context.tr('التاريخ', 'Date'), dateStr),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.tr('إغلاق', 'Close')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Color _getStatusColor(TripStatus status) {
    switch (status) {
      case TripStatus.pending:
        return Colors.orange;
      case TripStatus.accepted:
        return Colors.blue;
      case TripStatus.paid:
      case TripStatus.enRoutePickup:
      case TripStatus.arrivedPickup:
      case TripStatus.lifted:
      case TripStatus.liftedConfirmed:
      case TripStatus.enRouteDropoff:
      case TripStatus.arrivedDropoff:
      case TripStatus.vehicleDropped:
        return Colors.teal;
      case TripStatus.completed:
        return Colors.green;
      case TripStatus.rejected:
      case TripStatus.cancelledByCustomer:
      case TripStatus.cancelledByDriver:
      case TripStatus.paymentTimeout:
        return Colors.red;
    }
  }
}
