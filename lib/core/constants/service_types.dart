import 'package:flutter/material.dart';

/// Vehicle/service types configuration with icons
class ServiceTypes {
  // Type constants (values stored in DB)
  static const String salon = 'سيارة صالون';
  static const String fourWheel = 'دفع رباعي';
  static const String van = 'فان';
  static const String miniBus = 'باص صغير';
  static const String bigBus = 'باص كبير';
  static const String motorcycle = 'دراجة نارية';
  static const String sportsCar = 'سيارة رياضية';

  static const List<String> all = [
    salon,
    fourWheel,
    van,
    miniBus,
    bigBus,
    motorcycle,
    sportsCar,
  ];

  /// Icon for each vehicle type
  static IconData getIcon(String type) {
    switch (type) {
      case salon:
        return Icons.directions_car;
      case fourWheel:
        return Icons.directions_car_filled;
      case van:
        return Icons.airport_shuttle;
      case miniBus:
        return Icons.directions_bus;
      case bigBus:
        return Icons.directions_bus_filled;
      case motorcycle:
        return Icons.two_wheeler;
      case sportsCar:
        return Icons.sports_motorsports;
      default:
        return Icons.local_shipping;
    }
  }

  /// Emoji for each vehicle type (legacy, for backward display)
  static String getEmoji(String type) {
    switch (type) {
      case salon:
        return '🚗';
      case fourWheel:
        return '🚙';
      case van:
        return '🚐';
      case miniBus:
        return '🚌';
      case bigBus:
        return '🚍';
      case motorcycle:
        return '🏍️';
      case sportsCar:
        return '🏎️';
      default:
        return '🚛';
    }
  }

  /// Asset image path for each vehicle type (null means use icon fallback)
  static String? getImageAsset(String type) {
    switch (type) {
      case salon:
        return 'assets/images/vehicle_sedan.png';
      case fourWheel:
        return 'assets/images/vehicle_4x4.png';
      case van:
        return 'assets/images/vehicle_van.png';
      case miniBus:
        return 'assets/images/vehicle_bus.png';
      case bigBus:
        return 'assets/images/vehicle_bigbus.png';
      case motorcycle:
        return 'assets/images/vehicle_motorcycle.png';
      case sportsCar:
        return 'assets/images/vehicle_sports.png';
      default:
        return null;
    }
  }
}
