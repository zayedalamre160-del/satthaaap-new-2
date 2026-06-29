import '../enums/enums.dart';

/// Profile data model - type-safe representation of a user profile.
class Profile {
  final String id;
  final String? fullName;
  final String? phone;
  final UserRole role;
  final String? avatarUrl;
  final bool isOnline;
  final double? lat;
  final double? lng;
  final String? vehicleType;
  final String? vehiclePlate;
  final double walletBalance;
  final double? rating;
  final int? totalTrips;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Profile({
    required this.id,
    this.fullName,
    this.phone,
    required this.role,
    this.avatarUrl,
    this.isOnline = false,
    this.lat,
    this.lng,
    this.vehicleType,
    this.vehiclePlate,
    this.walletBalance = 0.0,
    this.rating,
    this.totalTrips,
    this.createdAt,
    this.updatedAt,
  });

  /// Create a Profile from a JSON map (database row).
  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      phone: json['phone'] as String?,
      role: UserRole.fromString(json['role'] as String? ?? 'customer'),
      avatarUrl: json['avatar_url'] as String?,
      isOnline: json['is_online'] as bool? ?? false,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      vehicleType: json['vehicle_type'] as String?,
      vehiclePlate: json['vehicle_plate'] as String?,
      walletBalance: (json['wallet_balance'] as num?)?.toDouble() ?? 0.0,
      rating: ((json['average_rating'] ?? json['rating']) as num?)?.toDouble(),
      totalTrips: json['total_trips'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  /// Convert to JSON map for database operations.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (fullName != null) 'full_name': fullName,
      if (phone != null) 'phone': phone,
      'role': role.toDbString(),
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      'is_online': isOnline,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (vehicleType != null) 'vehicle_type': vehicleType,
      if (vehiclePlate != null) 'vehicle_plate': vehiclePlate,
      'wallet_balance': walletBalance,
      if (rating != null) 'average_rating': rating,
      if (totalTrips != null) 'total_trips': totalTrips,
    };
  }

  /// Create a copy with modified fields.
  Profile copyWith({
    String? id,
    String? fullName,
    String? phone,
    UserRole? role,
    String? avatarUrl,
    bool? isOnline,
    double? lat,
    double? lng,
    String? vehicleType,
    String? vehiclePlate,
    double? walletBalance,
    double? rating,
    int? totalTrips,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Profile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isOnline: isOnline ?? this.isOnline,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      vehicleType: vehicleType ?? this.vehicleType,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
      walletBalance: walletBalance ?? this.walletBalance,
      rating: rating ?? this.rating,
      totalTrips: totalTrips ?? this.totalTrips,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Whether this profile is a driver.
  bool get isDriver => role == UserRole.driver;

  /// Whether this profile is a customer.
  bool get isCustomer => role == UserRole.customer;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Profile && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Profile(id: $id, name: $fullName, role: ${role.name})';
}
