import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/enums.dart';
import '../../trip/trip_controller.dart';
import 'widgets/customer_tracking_widgets.dart';
import 'mixins/customer_tracking_map_mixin.dart';

/// شاشة تتبع الرحلة للعميل - عرض حالة الرحلة والإشعارات
class CustomerTripTrackingScreen extends ConsumerStatefulWidget {
  final String tripId;

  const CustomerTripTrackingScreen({super.key, required this.tripId});

  @override
  ConsumerState<CustomerTripTrackingScreen> createState() =>
      _CustomerTripTrackingScreenState();
}

class _CustomerTripTrackingScreenState
    extends ConsumerState<CustomerTripTrackingScreen>
    with CustomerTrackingMapMixin {
  TripStatus? _previousStatus;
  bool _ratingShown = false;

  @override
  void initState() {
    super.initState();
    initCustomerMapResources();
    Future.microtask(() {
      ref.read(tripControllerProvider.notifier).startTripStream(widget.tripId);
    });
  }

  @override
  void dispose() {
    disposeCustomerMapResources();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tripState = ref.watch(tripControllerProvider);
    final trip = tripState.activeTrip;

    // الاستماع لتغييرات الحالة
    ref.listen(tripControllerProvider, (prev, next) {
      if (next.activeTrip == null) return;
      final newStatus = next.tripStatus;
      if (newStatus != null && newStatus != _previousStatus) {
        _showStatusNotification(newStatus);
        _previousStatus = newStatus;

        if (newStatus == TripStatus.completed && !_ratingShown) {
          _ratingShown = true;
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              _showRatingDialog(next.activeTrip!);
            }
          });
        }
      }
    });

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تتبع الرحلة')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final status = tripState.tripStatus ?? TripStatus.pending;
    final driverName = trip['driver_name'] as String? ?? 'السائق';
    final price = (trip['price'] as num?)?.toDouble() ?? 0;

    return PopScope(
      canPop: true,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تتبع الرحلة'),
          automaticallyImplyLeading: true,
          actions: [],
        ),
        body: Stack(
          children: [
            buildCustomerLiveMap(trip, status, context),
            // زر إلغاء الرحلة
            if (status.canBeCancelled)
              Positioned(
                bottom: MediaQuery.of(context).size.height * 0.25,
                left: 16,
                child: FloatingActionButton(
                  heroTag: 'customer_cancel_trip_btn',
                  backgroundColor: AppTheme.errorRed,
                  onPressed: () => _showCancelDialog(),
                  child: const Icon(Icons.cancel, color: Colors.white),
                ),
              ),
            DraggableScrollableSheet(
              initialChildSize: 0.45,
              minChildSize: 0.15,
              maxChildSize: 0.85,
              builder: (context, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    boxShadow: [
                      BoxShadow(color: Colors.black26, blurRadius: 10),
                    ],
                  ),
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.only(bottom: 100, top: 12),
                    child: Column(
                      children: [
                        // مؤشر السحب
                        Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: AppTheme.textMuted,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(height: 12),
                        CustomerTrackingDriverInfoCard(
                          driverName: driverName,
                          price: price,
                          status: status,
                          statusColor: _getStatusColor(status),
                        ),
                        CustomerTrackingStatusCard(
                          status: status,
                          title: _getStatusTitle(status),
                          description: _getStatusDescription(status),
                          icon: _getStatusIcon(status),
                          color: _getStatusColor(status),
                        ),
                        if (status == TripStatus.lifted)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: _buildConfirmPickupButton(),
                          ),
                        const SizedBox(height: 12),
                        const SizedBox(height: 12),
                        CustomerTrackingTimeline(status: status),
                        if (status == TripStatus.completed)
                          CustomerTrackingCompletedCard(
                            onHomePressed: () {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // الحوارات والإشعارات
  // ═══════════════════════════════════════════════

  void _showCancelDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء الرحلة؟'),
        content: const Text('هل أنت متأكد من إلغاء هذه الرحلة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            child: const Text('نعم، ألغِ'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref
          .read(tripControllerProvider.notifier)
          .cancelTripById(widget.tripId);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إلغاء الرحلة'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _showRatingDialog(Map<String, dynamic> trip) {
    final driverName = trip['driver_name'] ?? 'السائق';
    int selectedRating = 0;
    final commentController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: AppTheme.successGreen,
                      size: 64,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'تمت الرحلة بنجاح!',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'كيف كانت تجربتك مع $driverName؟',
                    style: TextStyle(color: AppTheme.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return GestureDetector(
                        onTap: () =>
                            setDialogState(() => selectedRating = index + 1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            index < selectedRating
                                ? Icons.star
                                : Icons.star_border,
                            color: Colors.amber,
                            size: 40,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getRatingText(selectedRating),
                    style: TextStyle(
                      color: Colors.amber[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: commentController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'أضف تعليقًا (اختياري)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: AppTheme.darkBg,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('تخطي'),
              ),
              ElevatedButton.icon(
                onPressed: isSubmitting || selectedRating == 0
                    ? null
                    : () async {
                        setDialogState(() => isSubmitting = true);
                        final messenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);
                        final dialogNavigator = Navigator.of(ctx);
                        try {
                          final updateData = <String, dynamic>{
                            'customer_rating': selectedRating,
                          };
                          final comment = commentController.text.trim();
                          if (comment.isNotEmpty) {
                            updateData['customer_comment'] = comment;
                          }
                          await Supabase.instance.client
                              .from('trips')
                              .update(updateData)
                              .eq('id', widget.tripId);
                          if (mounted) {
                            dialogNavigator.pop();
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('شكراً لتقييمك!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            navigator.popUntil((route) => route.isFirst);
                          }
                        } catch (e) {
                          debugPrint('❌ Rating error: $e');
                          setDialogState(() => isSubmitting = false);
                          try {
                            await Supabase.instance.client
                                .from('trips')
                                .update({'customer_rating': selectedRating})
                                .eq('id', widget.tripId);
                            if (mounted) {
                              dialogNavigator.pop();
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('شكراً لتقييمك!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              navigator.popUntil((route) => route.isFirst);
                            }
                          } catch (e2) {
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text('خطأ: $e2'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(isSubmitting ? 'جارٍ الإرسال...' : 'إرسال'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.warningAmber,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildConfirmPickupButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.orange.withValues(alpha: 0.15),
            Colors.amber.withValues(alpha: 0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.orange.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.orange,
            size: 40,
          ),
          const SizedBox(height: 12),
          const Text(
            'السائق يطلب تأكيدك على رفع السيارة',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'يرجى التأكد من أن سيارتك تم رفعها قبل التأكيد',
            style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showLiftConfirmationDialog(),
              icon: const Icon(Icons.verified_user),
              label: const Text(
                'هل تم رفع السيارة؟',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showLiftConfirmationDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_rounded,
                color: Colors.red,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Text('تنبيه مهم'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: const Text(
                'نحن نخلي مسؤوليتنا الكامله عن المركبه ولن تتمكن من الغاء الرحله بعد هذا الاختيار',
                style: TextStyle(fontSize: 14, height: 1.5, color: Colors.red),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'هل أنت متأكد من أن السيارة تم رفعها وتريد المتابعة؟',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'لا، تراجع',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('نعم، أؤكد'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(tripControllerProvider.notifier)
            .updateToStatus(TripStatus.liftedConfirmed);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم تأكيد رفع السيارة بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  // ═══════════════════════════════════════════════
  // إشعارات الحالة
  // ═══════════════════════════════════════════════

  void _showStatusNotification(TripStatus status) {
    final message = _getNotificationMessage(status);
    if (message != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(_getStatusIcon(status), color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: _getStatusColor(status),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════
  // بيانات الحالات
  // ═══════════════════════════════════════════════

  String? _getNotificationMessage(TripStatus status) {
    switch (status) {
      case TripStatus.enRoutePickup:
        return 'السائق في الطريق إليك';
      case TripStatus.arrivedPickup:
        return 'السائق وصل إلى موقعك';
      case TripStatus.lifted:
        return 'السائق يطلب تأكيدك على رفع المركبة';
      case TripStatus.liftedConfirmed:
        return 'تم تأكيد رفع المركبة - السائق يستمر';
      case TripStatus.enRouteDropoff:
        return 'السائق في الطريق لموقع تسليم المركبة';
      case TripStatus.arrivedDropoff:
        return 'السائق وصل لموقع تسليم المركبة';
      case TripStatus.vehicleDropped:
        return 'تم إنزال مركبتك';
      case TripStatus.completed:
        return 'تمت الرحلة بنجاح!';
      default:
        return null;
    }
  }

  String _getStatusTitle(TripStatus status) {
    switch (status) {
      case TripStatus.paid:
        return 'في انتظار السائق';
      case TripStatus.enRoutePickup:
        return 'السائق في الطريق';
      case TripStatus.arrivedPickup:
        return 'السائق وصل';
      case TripStatus.lifted:
        return 'في انتظار تأكيدك';
      case TripStatus.liftedConfirmed:
        return 'تم تأكيد الرفع';
      case TripStatus.enRouteDropoff:
        return 'في الطريق للتسليم';
      case TripStatus.arrivedDropoff:
        return 'وصل لموقع التسليم';
      case TripStatus.vehicleDropped:
        return 'تم إنزال المركبة';
      case TripStatus.completed:
        return 'تمت الرحلة';
      default:
        return status.arabicName;
    }
  }

  String _getStatusDescription(TripStatus status) {
    switch (status) {
      case TripStatus.paid:
        return 'السائق سيبدأ الرحلة قريباً';
      case TripStatus.enRoutePickup:
        return 'السائق متجه إلى موقعك الآن';
      case TripStatus.arrivedPickup:
        return 'السائق في انتظارك عند الموقع';
      case TripStatus.lifted:
        return 'يرجى تأكيد أن مركبتك تم رفعها';
      case TripStatus.liftedConfirmed:
        return 'تم التأكيد - السائق يستكمل الرحلة';
      case TripStatus.enRouteDropoff:
        return 'مركبتك في الطريق لموقع التسليم';
      case TripStatus.arrivedDropoff:
        return 'السائق وصل ويقوم بإنزال المركبة';
      case TripStatus.vehicleDropped:
        return 'تم إنزال مركبتك بنجاح';
      case TripStatus.completed:
        return 'شكراً لاستخدامك ديسكافري';
      default:
        return '';
    }
  }

  IconData _getStatusIcon(TripStatus status) {
    switch (status) {
      case TripStatus.paid:
        return Icons.hourglass_empty;
      case TripStatus.enRoutePickup:
        return Icons.directions_car;
      case TripStatus.arrivedPickup:
        return Icons.location_on;
      case TripStatus.lifted:
        return Icons.hourglass_top;
      case TripStatus.liftedConfirmed:
        return Icons.verified_user;
      case TripStatus.enRouteDropoff:
        return Icons.route;
      case TripStatus.arrivedDropoff:
        return Icons.flag;
      case TripStatus.vehicleDropped:
        return Icons.car_rental;
      case TripStatus.completed:
        return Icons.check_circle;
      default:
        return Icons.info;
    }
  }

  Color _getStatusColor(TripStatus status) {
    switch (status) {
      case TripStatus.paid:
        return Colors.blue;
      case TripStatus.enRoutePickup:
        return Colors.orange;
      case TripStatus.arrivedPickup:
        return Colors.purple;
      case TripStatus.lifted:
        return Colors.orange;
      case TripStatus.liftedConfirmed:
        return Colors.purple;
      case TripStatus.enRouteDropoff:
        return Colors.indigo;
      case TripStatus.arrivedDropoff:
        return Colors.green;
      case TripStatus.vehicleDropped:
        return Colors.green;
      case TripStatus.completed:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getRatingText(int rating) {
    switch (rating) {
      case 1:
        return 'سيء جداً';
      case 2:
        return 'سيء';
      case 3:
        return 'مقبول';
      case 4:
        return 'جيد';
      case 5:
        return 'ممتاز!';
      default:
        return 'اختر تقييمك';
    }
  }
}
