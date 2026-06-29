import 'package:flutter/widgets.dart';
import '../utils/extensions.dart';

/// Trip Status Enum for type-safe status handling
/// متوافق مع قاعدة البيانات
enum TripStatus {
  pending,
  rejected,
  cancelledByCustomer,
  cancelledByDriver,
  accepted,
  paymentTimeout,
  paid,
  enRoutePickup, // السائق في الطريق للعميل
  arrivedPickup, // السائق وصل موقع العميل
  lifted, // السائق ضغط رفع المركبة - في انتظار تأكيد العميل
  liftedConfirmed, // العميل أكد رفع المركبة - يمكن إكمال الرحلة
  enRouteDropoff, // في الطريق لتسليم المركبة
  arrivedDropoff, // وصل موقع تسليم المركبة
  vehicleDropped, // تم إنزال المركبة
  completed;

  /// Convert from database string to enum
  static TripStatus fromString(String status) {
    switch (status) {
      case 'pending':
        return TripStatus.pending;
      case 'rejected':
        return TripStatus.rejected;
      case 'cancelled_by_customer':
        return TripStatus.cancelledByCustomer;
      case 'cancelled_by_driver':
        return TripStatus.cancelledByDriver;
      case 'accepted':
        return TripStatus.accepted;
      case 'payment_timeout':
        return TripStatus.paymentTimeout;
      case 'paid':
        return TripStatus.paid;
      case 'en_route_pickup':
        return TripStatus.enRoutePickup;
      case 'arrived_pickup':
        return TripStatus.arrivedPickup;
      case 'lifted':
        return TripStatus.lifted;
      case 'lifted_confirmed':
        return TripStatus.liftedConfirmed;
      case 'en_route_dropoff':
        return TripStatus.enRouteDropoff;
      case 'arrived_dropoff':
        return TripStatus.arrivedDropoff;
      case 'vehicle_dropped':
        return TripStatus.vehicleDropped;
      case 'completed':
        return TripStatus.completed;
      default:
        return TripStatus.pending;
    }
  }

  /// Convert enum to database string
  String toDbString() {
    switch (this) {
      case TripStatus.pending:
        return 'pending';
      case TripStatus.rejected:
        return 'rejected';
      case TripStatus.cancelledByCustomer:
        return 'cancelled_by_customer';
      case TripStatus.cancelledByDriver:
        return 'cancelled_by_driver';
      case TripStatus.accepted:
        return 'accepted';
      case TripStatus.paymentTimeout:
        return 'payment_timeout';
      case TripStatus.paid:
        return 'paid';
      case TripStatus.enRoutePickup:
        return 'en_route_pickup';
      case TripStatus.arrivedPickup:
        return 'arrived_pickup';
      case TripStatus.lifted:
        return 'lifted';
      case TripStatus.liftedConfirmed:
        return 'lifted_confirmed';
      case TripStatus.enRouteDropoff:
        return 'en_route_dropoff';
      case TripStatus.arrivedDropoff:
        return 'arrived_dropoff';
      case TripStatus.vehicleDropped:
        return 'vehicle_dropped';
      case TripStatus.completed:
        return 'completed';
    }
  }

  /// Arabic display name
  String get arabicName {
    switch (this) {
      case TripStatus.pending:
        return 'في انتظار السائق';
      case TripStatus.rejected:
        return 'مرفوض';
      case TripStatus.cancelledByCustomer:
        return 'ملغي من العميل';
      case TripStatus.cancelledByDriver:
        return 'ملغي من السائق';
      case TripStatus.accepted:
        return 'في انتظار الدفع';
      case TripStatus.paymentTimeout:
        return 'انتهت مهلة الدفع';
      case TripStatus.paid:
        return 'تم الدفع';
      case TripStatus.enRoutePickup:
        return 'السائق في الطريق';
      case TripStatus.arrivedPickup:
        return 'السائق وصل';
      case TripStatus.lifted:
        return 'في انتظار تأكيد العميل';
      case TripStatus.liftedConfirmed:
        return 'تم تأكيد رفع المركبة';
      case TripStatus.enRouteDropoff:
        return 'في الطريق للتسليم';
      case TripStatus.arrivedDropoff:
        return 'وصل للتسليم';
      case TripStatus.vehicleDropped:
        return 'تم إنزال المركبة';
      case TripStatus.completed:
        return 'مكتملة';
    }
  }

  /// Translated display name
  String getName(BuildContext context) {
    switch (this) {
      case TripStatus.pending:
        return context.tr('في انتظار السائق', 'Awaiting Driver');
      case TripStatus.rejected:
        return context.tr('مرفوض', 'Rejected');
      case TripStatus.cancelledByCustomer:
        return context.tr('ملغي من العميل', 'Cancelled by Customer');
      case TripStatus.cancelledByDriver:
        return context.tr('ملغي من السائق', 'Cancelled by Driver');
      case TripStatus.accepted:
        return context.tr('في انتظار الدفع', 'Pending Payment');
      case TripStatus.paymentTimeout:
        return context.tr('انتهت مهلة الدفع', 'Payment Timeout');
      case TripStatus.paid:
        return context.tr('تم الدفع', 'Paid');
      case TripStatus.enRoutePickup:
        return context.tr('السائق في الطريق', 'Driver on the way');
      case TripStatus.arrivedPickup:
        return context.tr('السائق وصل', 'Driver Arrived');
      case TripStatus.lifted:
        return context.tr(
          'في انتظار تأكيد العميل',
          'Awaiting Customer Confirmation',
        );
      case TripStatus.liftedConfirmed:
        return context.tr('تم تأكيد رفع المركبة', 'Vehicle Lift Confirmed');
      case TripStatus.enRouteDropoff:
        return context.tr('في الطريق للتسليم', 'En route to Dropoff');
      case TripStatus.arrivedDropoff:
        return context.tr('وصل للتسليم', 'Arrived at Dropoff');
      case TripStatus.vehicleDropped:
        return context.tr('تم إنزال المركبة', 'Vehicle Dropped');
      case TripStatus.completed:
        return context.tr('مكتملة', 'Completed');
    }
  }

  /// Check if trip is in an active state (ongoing) - after payment
  bool get isOngoing {
    return [
      TripStatus.paid,
      TripStatus.enRoutePickup,
      TripStatus.arrivedPickup,
      TripStatus.lifted,
      TripStatus.liftedConfirmed,
      TripStatus.enRouteDropoff,
      TripStatus.arrivedDropoff,
      TripStatus.vehicleDropped,
    ].contains(this);
  }

  /// Check if trip is pending payment
  bool get isPendingPayment => this == TripStatus.accepted;

  /// هل تم دفع الرحلة فعلاً؟ (حالة paid أو أي حالة بعدها)
  /// يُستخدم لتحديد ما إذا كان يجب إرجاع المبلغ عند الإلغاء
  bool get wasPaid {
    return index >= TripStatus.paid.index && !isTerminal;
  }

  /// Check if trip is terminal (ended)
  bool get isTerminal {
    return [
      TripStatus.rejected,
      TripStatus.cancelledByCustomer,
      TripStatus.cancelledByDriver,
      TripStatus.paymentTimeout,
      TripStatus.completed,
    ].contains(this);
  }

  /// هل يمكن إلغاء الرحلة في هذه الحالة؟
  /// الإلغاء ممكن حتى حالة lifted (في انتظار تأكيد العميل)
  /// بعد liftedConfirmed لا يمكن الإلغاء
  bool get canBeCancelled {
    return ![
      TripStatus.liftedConfirmed, // بعد تأكيد العميل لا يمكن الإلغاء
      TripStatus.enRouteDropoff,
      TripStatus.arrivedDropoff,
      TripStatus.vehicleDropped,
      TripStatus.completed,
      TripStatus.rejected,
      TripStatus.cancelledByCustomer,
      TripStatus.cancelledByDriver,
      TripStatus.paymentTimeout,
    ].contains(this);
  }

  /// هل السائق ينتظر تأكيد العميل لرفع المركبة؟
  bool get isWaitingCustomerConfirmation => this == TripStatus.lifted;

  /// هل يمكن للسائق الاستمرار في الرحلة؟
  /// فقط بعد تأكيد العميل (liftedConfirmed)
  bool get canDriverProceedAfterLift => this == TripStatus.liftedConfirmed;
}
