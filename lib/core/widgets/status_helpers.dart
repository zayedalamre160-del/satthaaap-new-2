import 'package:flutter/material.dart';
import '../enums/enums.dart';

/// Shared helper functions for trip status display.
/// Used by both customer and driver tracking screens.
class TripStatusHelpers {
  /// Get the color associated with a trip status.
  static Color getStatusColor(TripStatus status) {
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

  /// Get the icon associated with a trip status.
  static IconData getStatusIcon(TripStatus status) {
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
}
