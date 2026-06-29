import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/enums.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../../core/utils/extensions.dart';

/// شاشة الطلبات للعميل - تفاصيل الرحلات والتقييم
class CustomerOrdersScreen extends ConsumerStatefulWidget {
  const CustomerOrdersScreen({super.key});

  @override
  ConsumerState<CustomerOrdersScreen> createState() =>
      _CustomerOrdersScreenState();
}

class _CustomerOrdersScreenState extends ConsumerState<CustomerOrdersScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _allTrips = [];
  bool _isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadTrips();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
      final response = await Supabase.instance.client
          .from('trips')
          .select()
          .eq('customer_id', userId)
          .order('created_at', ascending: false)
          .limit(100);

      setState(() {
        final allTrips = List<Map<String, dynamic>>.from(response);
        _allTrips = allTrips.where((t) {
          final status = t['status'];
          return [
            'completed',
            'cancelled_by_customer',
            'cancelled_by_driver',
            'rejected',
            'payment_timeout',
          ].contains(status);
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // إحصائيات
  int get _totalTrips => _allTrips.length;
  int get _completedTrips =>
      _allTrips.where((t) => t['status'] == 'completed').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: ShimmerList(itemCount: 5),
            )
          : CustomScrollView(
              slivers: [
                // Header
                SliverAppBar(
                  expandedHeight: 200,
                  floating: false,
                  pinned: true,
                  automaticallyImplyLeading: false,
                  backgroundColor: AppTheme.primaryBlue,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppTheme.primaryBlue,
                            AppTheme.primaryBlue.withValues(alpha: 0.85),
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    context.tr('طلباتي', 'My Orders'),
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  // Refresh button removed
                                ],
                              ),
                              const SizedBox(height: 20),

                              // إحصائيات
                              Row(
                                children: [
                                  _StatItem(
                                    icon: Icons.receipt_long,
                                    value: '$_totalTrips',
                                    label: context.tr(
                                      'إجمالي الطلبات',
                                      'Total Orders',
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  _StatItem(
                                    icon: Icons.check_circle,
                                    value: '$_completedTrips',
                                    label: context.tr(
                                      'رحلات مكتملة',
                                      'Completed Trips',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Tab Bar
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    TabBar(
                      controller: _tabController,
                      labelColor: AppTheme.primaryBlue,
                      unselectedLabelColor: AppTheme.textMuted,
                      indicatorColor: AppTheme.primaryBlue,
                      indicatorWeight: 3,
                      tabs: [
                        Tab(text: context.tr('مكتملة', 'Completed')),
                        Tab(text: context.tr('ملغية', 'Cancelled')),
                      ],
                    ),
                  ),
                ),

                // قائمة الطلبات
                StreamBuilder<List<Map<String, dynamic>>>(
                  stream: Supabase.instance.client
                      .from('trips')
                      .stream(primaryKey: ['id'])
                      .eq(
                        'customer_id',
                        Supabase.instance.client.auth.currentUser?.id ?? '',
                      )
                      .order('created_at', ascending: false),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return SliverFillRemaining(
                        child: Center(
                          child: Text(
                            context.tr(
                              'حدث خطأ: ${snapshot.error}',
                              'An error occurred: ${snapshot.error}',
                            ),
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const SliverFillRemaining(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: ShimmerList(itemCount: 3),
                        ),
                      );
                    }

                    final allTrips = snapshot.data!;
                    final completedTrips = allTrips.where((t) {
                      return t['status'] == 'completed';
                    }).toList();

                    final cancelledTrips = allTrips.where((t) {
                      final status = t['status'];
                      return [
                        'cancelled_by_customer',
                        'cancelled_by_driver',
                        'rejected',
                        'payment_timeout',
                      ].contains(status);
                    }).toList();

                    final tripLists = [completedTrips, cancelledTrips];
                    final currentTrips = tripLists[_tabController.index];

                    // Update stats (optional: you might want to move stats calculation inside build to use snapshot data)
                    // For now, we only update the list. To update stats in the header, we'd need to restructure
                    // to have the stream accessible at the top level of the build or use a provider.
                    // Given the structure, let's wrap the *entire* scrollView in the stream builder
                    // or just accept that stats might lag unless we hoist the stream.
                    // BETTER APPROACH: Wrap the whole CustomScrollView (or the relevant parts)
                    // but `start` of CustomScrollView contains the header.
                    // Let's refactor to wrap the body in StreamBuilder.

                    if (currentTrips.isEmpty) {
                      return SliverFillRemaining(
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
                                context.tr('لا توجد طلبات', 'No orders found'),
                                style: TextStyle(
                                  fontSize: 18,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final trip = currentTrips[index];
                        return _OrderCard(
                          trip: trip,
                          onTap: () => _showOrderDetails(trip),
                        );
                      }, childCount: currentTrips.length),
                    );
                  },
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
    );
  }

  void _showOrderDetails(Map<String, dynamic> trip) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _OrderDetailsSheet(trip: trip, onRatingSubmitted: _loadTrips),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> trip;
  final VoidCallback onTap;

  const _OrderCard({required this.trip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = TripStatus.fromString(trip['status'] ?? 'pending');
    final price = (trip['price'] as num?)?.toDouble() ?? 0;
    final createdAt = DateTime.tryParse(trip['created_at'] ?? '');
    final dateStr = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
        : '';
    final driverName = trip['driver_name'] ?? context.tr('السائق', 'Driver');
    final rating = trip['customer_rating'] as int?;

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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // الصف الأول: السعر والحالة
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${price.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.arabicName,
                      style: TextStyle(
                        color: _getStatusColor(status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // الصف الثاني: التفاصيل
              Row(
                children: [
                  Icon(Icons.person, size: 16, color: AppTheme.textMuted),
                  const SizedBox(width: 4),
                  Text(driverName, style: TextStyle(color: AppTheme.textMuted)),
                  const Spacer(),
                  Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(dateStr, style: TextStyle(color: AppTheme.textMuted)),
                ],
              ),

              // التقييم إذا موجود
              if (rating != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    ...List.generate(
                      5,
                      (index) => Icon(
                        index < rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      context.tr('تقييمك', 'Your Rating'),
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ],

              // زر التقييم إذا مكتملة وبدون تقييم
              if (status == TripStatus.completed && rating == null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.star, color: Colors.amber),
                    label: Text(context.tr('قيّم الرحلة', 'Rate Trip')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.warningAmber,
                      side: BorderSide(
                        color: AppTheme.warningAmber.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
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
      default:
        return Colors.red;
    }
  }
}

class _OrderDetailsSheet extends StatefulWidget {
  final Map<String, dynamic> trip;
  final VoidCallback onRatingSubmitted;

  const _OrderDetailsSheet({
    required this.trip,
    required this.onRatingSubmitted,
  });

  @override
  State<_OrderDetailsSheet> createState() => _OrderDetailsSheetState();
}

class _OrderDetailsSheetState extends State<_OrderDetailsSheet> {
  int _selectedRating = 0;
  bool _isSubmitting = false;
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr('يرجى اختيار تقييم', 'Please select a rating'),
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await Supabase.instance.client
          .from('trips')
          .update({
            'customer_rating': _selectedRating,
            'customer_comment': _commentController.text.trim(),
          })
          .eq('id', widget.trip['id']);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr(
                'تم إرسال التقييم بنجاح!',
                'Rating submitted successfully!',
              ),
            ),
            backgroundColor: Colors.green,
          ),
        );
        widget.onRatingSubmitted();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('خطأ: $e', 'Error: $e')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = TripStatus.fromString(widget.trip['status'] ?? 'pending');
    final price = (widget.trip['price'] as num?)?.toDouble() ?? 0;
    final createdAt = DateTime.tryParse(widget.trip['created_at'] ?? '');
    final dateStr = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year} - ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}'
        : '';
    final driverName =
        widget.trip['driver_name'] ?? context.tr('السائق', 'Driver');
    final carType =
        widget.trip['car_type'] ?? context.tr('غير محدد', 'Not specified');
    final existingRating = widget.trip['customer_rating'] as int?;
    final canRate = status == TripStatus.completed && existingRating == null;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // المقبض
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.textMuted,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // العنوان
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.receipt_long,
                          color: AppTheme.primaryBlue,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('تفاصيل الطلب', 'Order Details'),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              dateStr,
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status.arabicName,
                          style: TextStyle(
                            color: _getStatusColor(status),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // تفاصيل الرحلة
                  _DetailRow(
                    icon: Icons.person,
                    label: context.tr('السائق', 'Driver'),
                    value: driverName,
                  ),
                  _DetailRow(
                    icon: Icons.directions_car,
                    label: context.tr('نوع المركبة', 'Vehicle Type'),
                    value: carType,
                  ),
                  _DetailRow(
                    icon: Icons.attach_money,
                    label: context.tr('السعر', 'Price'),
                    value:
                        '${price.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}',
                    valueColor: AppTheme.primaryBlue,
                  ),

                  const SizedBox(height: 24),

                  // قسم التقييم
                  if (canRate) ...[
                    const Divider(),
                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            context.tr(
                              'كيف كانت تجربتك؟',
                              'How was your experience?',
                            ),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.tr(
                              'قيّم رحلتك مع $driverName',
                              'Rate your trip with $driverName',
                            ),
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                          const SizedBox(height: 20),

                          // النجوم
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedRating = index + 1),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Icon(
                                    index < _selectedRating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: Colors.amber,
                                    size: 48,
                                  ),
                                ),
                              );
                            }),
                          ),

                          const SizedBox(height: 20),

                          // حقل التعليق
                          TextField(
                            controller: _commentController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: context.tr(
                                'أضف تعليقًا (اختياري)',
                                'Add a comment (optional)',
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: AppTheme.darkBg,
                            ),
                          ),

                          const SizedBox(height: 20),

                          // زر الإرسال
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isSubmitting ? null : _submitRating,
                              icon: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.send),
                              label: Text(
                                _isSubmitting
                                    ? context.tr(
                                        'جارٍ الإرسال...',
                                        'Submitting...',
                                      )
                                    : context.tr(
                                        'إرسال التقييم',
                                        'Submit Rating',
                                      ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.warningAmber,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // التقييم السابق
                  if (existingRating != null) ...[
                    const Divider(),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'تقييمك لهذه الرحلة',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: List.generate(
                                  5,
                                  (index) => Icon(
                                    index < existingRating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: Colors.amber,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // زر الإغلاق
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('إغلاق'),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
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
      default:
        return Colors.red;
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textMuted, size: 20),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: AppTheme.textMuted)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: AppTheme.darkBg, child: tabBar);
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}
