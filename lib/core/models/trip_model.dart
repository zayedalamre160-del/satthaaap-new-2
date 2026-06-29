import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../enums/enums.dart';

/// Trip data model - type-safe representation of a trip record.
class Trip {
  final String id;
  final String customerId;
  final String driverId;
  final double pickupLat;
  final double pickupLng;
  final double dropoffLat;
  final double dropoffLng;
  final String carType;
  final double price;
  final TripStatus status;
  final String? customerVehiclePlate;
  final String? customerVehicleModel;
  final DateTime? driverResponseDeadline;
  final DateTime? paymentDeadline;
  final double? driverCurrentLat;
  final double? driverCurrentLng;
  final double? driverHeading;
  final int? driverRating;
  final String? ratingComment;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Trip({
    required this.id,
    required this.customerId,
    required this.driverId,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropoffLat,
    required this.dropoffLng,
    required this.carType,
    required this.price,
    required this.status,
    this.customerVehiclePlate,
    this.customerVehicleModel,
    this.driverResponseDeadline,
    this.paymentDeadline,
    this.driverCurrentLat,
    this.driverCurrentLng,
    this.driverHeading,
    this.driverRating,
    this.ratingComment,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create a Trip from a JSON map (database row).
  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json['id'] as String,
      customerId: json['customer_id'] as String,
      driverId: json['driver_id'] as String,
      pickupLat: (json['pickup_lat'] as num).toDouble(),
      pickupLng: (json['pickup_lng'] as num).toDouble(),
      dropoffLat: (json['dropoff_lat'] as num).toDouble(),
      dropoffLng: (json['dropoff_lng'] as num).toDouble(),
      carType: json['car_type'] as String,
      price: (json['price'] as num).toDouble(),
      status: TripStatus.fromString(json['status'] as String),
      customerVehiclePlate: json['customer_vehicle_plate'] as String?,
      customerVehicleModel: json['customer_vehicle_model'] as String?,
      driverResponseDeadline: json['driver_response_deadline'] != null
          ? DateTime.parse(json['driver_response_deadline'] as String)
          : null,
      paymentDeadline: json['payment_deadline'] != null
          ? DateTime.parse(json['payment_deadline'] as String)
          : null,
      driverCurrentLat: (json['driver_current_lat'] as num?)?.toDouble(),
      driverCurrentLng: (json['driver_current_lng'] as num?)?.toDouble(),
      driverHeading: (json['driver_heading'] as num?)?.toDouble(),
      driverRating: json['customer_rating'] as int?,
      ratingComment: json['customer_comment'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(
        (json['updated_at'] ?? json['created_at']) as String,
      ),
    );
  }

  /// Convert to JSON map for database operations.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_id': customerId,
      'driver_id': driverId,
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
      'dropoff_lat': dropoffLat,
      'dropoff_lng': dropoffLng,
      'car_type': carType,
      'price': price,
      'status': status.toDbString(),
      if (customerVehiclePlate != null)
        'customer_vehicle_plate': customerVehiclePlate,
      if (customerVehicleModel != null)
        'customer_vehicle_model': customerVehicleModel,
      if (driverResponseDeadline != null)
        'driver_response_deadline': driverResponseDeadline!.toIso8601String(),
      if (paymentDeadline != null)
        'payment_deadline': paymentDeadline!.toIso8601String(),
      if (driverCurrentLat != null) 'driver_current_lat': driverCurrentLat,
      if (driverCurrentLng != null) 'driver_current_lng': driverCurrentLng,
      if (driverHeading != null) 'driver_heading': driverHeading,
      if (driverRating != null) 'customer_rating': driverRating,
      if (ratingComment != null) 'customer_comment': ratingComment,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create a copy with modified fields.
  Trip copyWith({
    String? id,
    String? customerId,
    String? driverId,
    double? pickupLat,
    double? pickupLng,
    double? dropoffLat,
    double? dropoffLng,
    String? carType,
    double? price,
    TripStatus? status,
    String? customerVehiclePlate,
    String? customerVehicleModel,
    DateTime? driverResponseDeadline,
    DateTime? paymentDeadline,
    double? driverCurrentLat,
    double? driverCurrentLng,
    double? driverHeading,
    int? driverRating,
    String? ratingComment,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Trip(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      driverId: driverId ?? this.driverId,
      pickupLat: pickupLat ?? this.pickupLat,
      pickupLng: pickupLng ?? this.pickupLng,
      dropoffLat: dropoffLat ?? this.dropoffLat,
      dropoffLng: dropoffLng ?? this.dropoffLng,
      carType: carType ?? this.carType,
      price: price ?? this.price,
      status: status ?? this.status,
      customerVehiclePlate: customerVehiclePlate ?? this.customerVehiclePlate,
      customerVehicleModel: customerVehicleModel ?? this.customerVehicleModel,
      driverResponseDeadline:
          driverResponseDeadline ?? this.driverResponseDeadline,
      paymentDeadline: paymentDeadline ?? this.paymentDeadline,
      driverCurrentLat: driverCurrentLat ?? this.driverCurrentLat,
      driverCurrentLng: driverCurrentLng ?? this.driverCurrentLng,
      driverHeading: driverHeading ?? this.driverHeading,
      driverRating: driverRating ?? this.driverRating,
      ratingComment: ratingComment ?? this.ratingComment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Convenient getters for LatLng pairs
  LatLng get pickupLatLng => LatLng(pickupLat, pickupLng);
  LatLng get dropoffLatLng => LatLng(dropoffLat, dropoffLng);
  LatLng? get driverCurrentLatLng =>
      driverCurrentLat != null && driverCurrentLng != null
      ? LatLng(driverCurrentLat!, driverCurrentLng!)
      : null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Trip && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Trip(id: $id, status: ${status.toDbString()})';
}
