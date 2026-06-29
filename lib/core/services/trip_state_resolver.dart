import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../enums/enums.dart';

/// TripStateResolver - يحدد الشاشة المناسبة بناءً على حالة الرحلة النشطة
class TripStateResolver {
  final SupabaseClient _client;

  TripStateResolver(this._client);

  /// جلب الرحلة النشطة للمستخدم
  Future<Map<String, dynamic>?> getActiveTrip(
    String userId,
    UserRole role,
  ) async {
    try {
      final query = _client.from('trips').select();

      // تحديد الحقل المناسب بناءً على نوع المستخدم
      final field = role == UserRole.customer ? 'customer_id' : 'driver_id';

      // الحالات التي تعتبر "نشطة"
      final activeStatuses = [
        'pending',
        'accepted',
        'paid',
        'en_route_pickup',
        'arrived_pickup',
        'lifted',
        'lifted_confirmed',
        'en_route_dropoff',
        'arrived_dropoff',
        'vehicle_dropped',
      ];

      final response = await query
          .eq(field, userId)
          .inFilter('status', activeStatuses)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('❌ TripStateResolver.getActiveTrip error: $e');
      return null;
    }
  }

  /// تحديد الوجهة المناسبة بناءً على حالة الرحلة
  TripDestination getDestination(Map<String, dynamic> trip, UserRole role) {
    final statusStr = trip['status'] as String?;
    if (statusStr == null) return TripDestination.home;

    final status = TripStatus.fromString(statusStr);

    if (role == UserRole.customer) {
      return _getCustomerDestination(status, trip);
    } else {
      return _getDriverDestination(status, trip);
    }
  }

  /// وجهة العميل
  TripDestination _getCustomerDestination(
    TripStatus status,
    Map<String, dynamic> trip,
  ) {
    switch (status) {
      case TripStatus.pending:
        // شاشة انتظار موافقة السائق
        return TripDestination.waitingApproval;

      case TripStatus.accepted:
        // شاشة الدفع
        return TripDestination.payment;

      case TripStatus.paid:
      case TripStatus.enRoutePickup:
      case TripStatus.arrivedPickup:
      case TripStatus.lifted:
      case TripStatus.liftedConfirmed:
      case TripStatus.enRouteDropoff:
      case TripStatus.arrivedDropoff:
      case TripStatus.vehicleDropped:
        // شاشة التتبع
        return TripDestination.tracking;

      default:
        return TripDestination.home;
    }
  }

  /// وجهة السائق
  TripDestination _getDriverDestination(
    TripStatus status,
    Map<String, dynamic> trip,
  ) {
    switch (status) {
      case TripStatus.pending:
        // إشعار الطلب (لكن هذا يُعالج في driver_shell)
        return TripDestination.home;

      case TripStatus.accepted:
        // انتظار دفع العميل
        return TripDestination.waitingPayment;

      case TripStatus.paid:
      case TripStatus.enRoutePickup:
      case TripStatus.arrivedPickup:
      case TripStatus.lifted:
      case TripStatus.liftedConfirmed:
      case TripStatus.enRouteDropoff:
      case TripStatus.arrivedDropoff:
      case TripStatus.vehicleDropped:
        // شاشة التتبع
        return TripDestination.tracking;

      default:
        return TripDestination.home;
    }
  }
}

/// وجهات التوجيه الممكنة
enum TripDestination {
  home,
  waitingApproval,
  payment,
  waitingPayment,
  tracking,
}
