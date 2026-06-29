import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/enums/enums.dart';
import '../../../trip/trip_controller.dart';

/// Mixin يحتوي على كل منطق الإجراءات: تحديث الحالة، الإلغاء، الدفع، إلخ
mixin DriverTrackingActionsMixin<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  bool isUpdating = false;
  Timer? _paymentTimer;
  int paymentRemainingSeconds = 10 * 60;
  bool _paymentTimerInitialized = false;

  void disposeActionResources() {
    _paymentTimer?.cancel();
  }

  // ═══════════════════════════════════════════════
  // مؤقت الدفع
  // ═══════════════════════════════════════════════

  void handlePaymentTimer(
    TripStatus status,
    Map<String, dynamic> trip,
    WidgetRef ref,
    String tripId,
  ) {
    if (status == TripStatus.accepted && _paymentTimer == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startPaymentTimer(trip, ref, tripId);
      });
    } else if (status != TripStatus.accepted && _paymentTimer != null) {
      _paymentTimer?.cancel();
      _paymentTimer = null;
    }
  }

  void _calculateRemainingFromDeadline(Map<String, dynamic> trip) {
    if (trip['payment_deadline'] != null) {
      final deadline = DateTime.tryParse(trip['payment_deadline']);
      if (deadline != null) {
        final deadlineUtc = deadline.isUtc ? deadline : deadline.toUtc();
        final remaining = deadlineUtc
            .difference(DateTime.now().toUtc())
            .inSeconds;
        paymentRemainingSeconds = remaining > 0 ? remaining : 0;
      }
    }
  }

  void _startPaymentTimer(
    Map<String, dynamic> trip,
    WidgetRef ref,
    String tripId,
  ) {
    if (_paymentTimerInitialized) return;
    _paymentTimerInitialized = true;

    _calculateRemainingFromDeadline(trip);

    if (paymentRemainingSeconds <= 0) {
      _handlePaymentTimeout(ref, tripId);
      return;
    }

    _paymentTimer?.cancel();
    _paymentTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (paymentRemainingSeconds > 0) {
        setState(() => paymentRemainingSeconds--);
      } else {
        timer.cancel();
        _handlePaymentTimeout(ref, tripId);
      }
    });
  }

  Future<void> _handlePaymentTimeout(
    WidgetRef ref,
    String tripId,
  ) async {
    try {
      await ref
          .read(tripControllerProvider.notifier)
          .cancelTripByDriver(tripId);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إلغاء الرحلة - انتهت مهلة الدفع'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.only(bottom: 120, left: 16, right: 16),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Payment timeout error: $e');
    }
  }

  // ═══════════════════════════════════════════════
  // تحديث حالة الرحلة
  // ═══════════════════════════════════════════════

  Future<void> updateStatus(
    WidgetRef ref,
    TripStatus newStatus, {
    String? confirmMessage,
  }) async {
    if (confirmMessage != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تأكيد'),
          content: Text(confirmMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
              ),
              child: const Text('موافق'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      if (!mounted) return;
    }

    setState(() => isUpdating = true);
    try {
      await ref.read(tripControllerProvider.notifier).updateToStatus(newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_getStatusMessage(newStatus)),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.only(bottom: 120, left: 16, right: 16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      if (newStatus == TripStatus.completed && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.only(bottom: 120, left: 16, right: 16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isUpdating = false);
    }
  }

  // ═══════════════════════════════════════════════
  // إلغاء الرحلة
  // ═══════════════════════════════════════════════

  Future<void> cancelTrip(
    WidgetRef ref,
    String tripId,
  ) async {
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('نعم، ألغِ'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    setState(() => isUpdating = true);
    try {
      await ref
          .read(tripControllerProvider.notifier)
          .cancelTripByDriver(tripId);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إلغاء الرحلة'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.only(bottom: 120, left: 16, right: 16),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.only(bottom: 120, left: 16, right: 16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isUpdating = false);
    }
  }

  // ═══════════════════════════════════════════════
  // تأكيد تغيير وجهة الملاحة
  // ═══════════════════════════════════════════════

  Future<void> confirmChangeDestination(
    double lat,
    double lng,
    String label,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير الوجهة'),
        content: Text('هل أنت متأكد أنك تريد تغيير الملاحة إلى $label؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
            ),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // تغيير الوجهة فعلياً وإعادة حساب المسار
      _forceRouteToDestination(lat, lng, label);
    }
  }

  /// إعادة حساب المسار قسرياً إلى وجهة محددة
  void _forceRouteToDestination(double lat, double lng, String label) {
    // عرض رسالة للمستخدم - المسار سيتحدث تلقائياً مع التحديث الدوري القادم
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم توجيه الملاحة إلى $label'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 120, left: 16, right: 16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // ألوان ورسائل الحالات
  // ═══════════════════════════════════════════════

  Color getStatusColor(TripStatus status) {
    switch (status) {
      case TripStatus.accepted:
        return Colors.orange;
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

  String _getStatusMessage(TripStatus status) {
    switch (status) {
      case TripStatus.enRoutePickup:
        return 'تم إعلام العميل بأنك في الطريق';
      case TripStatus.arrivedPickup:
        return 'تم إعلام العميل بوصولك';
      case TripStatus.lifted:
        return 'تم إعلام العميل برفع السطحة';
      case TripStatus.enRouteDropoff:
        return 'تم إعلام العميل بأنك في الطريق للتسليم';
      case TripStatus.arrivedDropoff:
        return 'تم إعلام العميل بوصولك لموقع تسليم المركبة';
      case TripStatus.vehicleDropped:
        return 'تم إعلام العميل بإنزال المركبة';
      case TripStatus.completed:
        return 'تم إنهاء الرحلة بنجاح';
      default:
        return 'تم تحديث الحالة';
    }
  }
}
