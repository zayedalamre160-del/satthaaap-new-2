import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../constants/service_types.dart';

class PricingService {
  // Base fare in AED
  static const double baseFare = 50.0;
  // Cost per kilometer in AED
  static const double costPerKm = 5.0;
  // Minimum fare in AED
  static const double minimumFare = 100.0;

  /// Get the multiplier for each vehicle type.
  /// Larger/heavier vehicles cost more.
  static double _getTypeMultiplier(String carType) {
    switch (carType) {
      case ServiceTypes.motorcycle:
        return 0.8; // Cheaper for motorcycles
      case ServiceTypes.salon:
        return 1.0; // Standard rate
      case ServiceTypes.fourWheel:
        return 1.2; // 20% surcharge for 4x4
      case ServiceTypes.sportsCar:
        return 1.5; // 50% surcharge for sports cars (careful handling)
      case ServiceTypes.van:
        return 1.3; // 30% surcharge for vans
      case ServiceTypes.miniBus:
        return 1.5; // 50% surcharge for mini buses
      case ServiceTypes.bigBus:
        return 1.8; // 80% surcharge for big buses
      default:
        return 1.0;
    }
  }

  /// Calculate the estimated price for a trip based on distance.
  ///
  /// [pickup] and [dropoff] are the coordinates.
  /// [carType] is the vehicle type from ServiceTypes.
  static double calculatePrice({
    required LatLng pickup,
    required LatLng dropoff,
    String carType = ServiceTypes.salon,
  }) {
    // Calculate distance in meters
    final double distanceInMeters = Geolocator.distanceBetween(
      pickup.latitude,
      pickup.longitude,
      dropoff.latitude,
      dropoff.longitude,
    );

    // Convert to kilometers
    final double distanceInKm = distanceInMeters / 1000;

    // Calculate raw price
    double price = baseFare + (distanceInKm * costPerKm);

    // Apply vehicle type multiplier
    price *= _getTypeMultiplier(carType);

    // Ensure minimum fare
    if (price < minimumFare) {
      return minimumFare;
    }

    // Round to nearest 5 for cleaner pricing
    return (price / 5).ceil() * 5.0;
  }

  /// Format price with currency
  static String formatPrice(double price) {
    return '${price.toStringAsFixed(0)} درهم';
  }
}
