import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/enums/enums.dart';

/// Repository for Trip and Driver operations
class TripRepository {
  final SupabaseClient _client;

  TripRepository(this._client);

  /// Get nearby online drivers
  Future<List<Map<String, dynamic>>> getNearbyDrivers({String? carType}) async {
    debugPrint('🚗 TripRepository: Fetching online drivers (Type: $carType)');
    final query = _client
        .from('profiles')
        .select()
        .eq('role', 'driver')
        .eq('is_online', true);

    final response = await query;

    var drivers = List<Map<String, dynamic>>.from(response);

    // Filter by carType on client side (supports comma-separated vehicle_type)
    if (carType != null && carType.isNotEmpty) {
      drivers = drivers.where((d) {
        final driverTypes = (d['vehicle_type'] ?? '').toString();
        return driverTypes.split(',').map((e) => e.trim()).contains(carType);
      }).toList();
    }

    debugPrint('🚗 TripRepository: Found ${drivers.length} online drivers');
    return drivers;
  }

  /// Stream online drivers (real-time updates)
  Stream<List<Map<String, dynamic>>> streamOnlineDrivers({String? carType}) {
    debugPrint(
      '🚗 TripRepository: Starting online drivers stream (Type: $carType)',
    );
    return _client.from('profiles').stream(primaryKey: ['id']).eq('role', 'driver').map((
      data,
    ) {
      var onlineDrivers = data.where((d) => d['is_online'] == true).toList();

      debugPrint(
        '🔍 TripRepository: Total online drivers found: ${onlineDrivers.length}',
      );
      for (var d in onlineDrivers) {
        debugPrint(
          '   - Driver: ${d['full_name']}, Type: ${d['vehicle_type']}, Online: ${d['is_online']}',
        );
      }

      if (carType != null && carType.isNotEmpty) {
        // Support comma-separated vehicle_type (driver can accept multiple types)
        onlineDrivers = onlineDrivers.where((d) {
          final driverTypes = (d['vehicle_type'] ?? '').toString();
          // Check if the driver's vehicle_type contains the requested carType
          return driverTypes.split(',').map((e) => e.trim()).contains(carType);
        }).toList();
      }

      debugPrint(
        '🚗 TripRepository: Stream has ${onlineDrivers.length} online drivers',
      );
      return onlineDrivers;
    });
  }

  /// Create a new trip request
  Future<Map<String, dynamic>?> createTrip({
    required String customerId,
    required String driverId,
    required LatLng pickup,
    required LatLng dropoff,
    required String carType,
    required double price,
    String? customerVehiclePlate,
    String? customerVehicleModel,
  }) async {
    debugPrint('🚀 TripRepository: Creating trip...');
    debugPrint('   Customer: $customerId');
    debugPrint('   Driver: $driverId');
    debugPrint('   Pickup: ${pickup.latitude}, ${pickup.longitude}');
    debugPrint('   Dropoff: ${dropoff.latitude}, ${dropoff.longitude}');
    debugPrint('   CarType: $carType, Price: $price');
    if (customerVehiclePlate != null) {
      debugPrint(
        '   Customer Vehicle: $customerVehicleModel - $customerVehiclePlate',
      );
    }

    try {
      final now = DateTime.now();
      final tripData = <String, dynamic>{
        'customer_id': customerId,
        'driver_id': driverId,
        'pickup_lat': pickup.latitude,
        'pickup_lng': pickup.longitude,
        'dropoff_lat': dropoff.latitude,
        'dropoff_lng': dropoff.longitude,
        'car_type': carType,
        'price': price,
        'status': TripStatus.pending.toDbString(),
        'driver_response_deadline': now
            .add(const Duration(seconds: 60))
            .toIso8601String(),
      };

      // إضافة معلومات مركبة العميل إذا كانت متوفرة
      if (customerVehiclePlate != null && customerVehiclePlate.isNotEmpty) {
        tripData['customer_vehicle_plate'] = customerVehiclePlate;
      }
      if (customerVehicleModel != null && customerVehicleModel.isNotEmpty) {
        tripData['customer_vehicle_model'] = customerVehicleModel;
      }

      final response = await _client
          .from('trips')
          .insert(tripData)
          .select()
          .single();

      debugPrint('✅ TripRepository: Trip created successfully!');
      debugPrint('   Trip ID: ${response['id']}');
      return response;
    } catch (e, stackTrace) {
      debugPrint('❌ TripRepository: Error creating trip: $e');
      debugPrint('   Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Stream trip updates
  Stream<List<Map<String, dynamic>>> streamTrip(String tripId) {
    return _client.from('trips').stream(primaryKey: ['id']).eq('id', tripId);
  }

  /// Stream driver requests (for driver)
  Stream<List<Map<String, dynamic>>> streamDriverRequests(String driverId) {
    debugPrint('🔔 TripRepository: Starting stream for driver: $driverId');
    return _client
        .from('trips')
        .stream(primaryKey: ['id'])
        .eq('driver_id', driverId)
        .map((data) {
          final pendingRequests = data
              .where((t) => t['status'] == 'pending')
              .toList();
          debugPrint(
            '🔔 TripRepository: Received ${data.length} trips, ${pendingRequests.length} pending',
          );
          return pendingRequests;
        });
  }

  /// Get pending requests for driver (one-time fetch)
  Future<List<Map<String, dynamic>>> getDriverPendingRequests(
    String driverId,
  ) async {
    debugPrint(
      '🔔 TripRepository: Fetching pending requests for driver: $driverId',
    );
    final response = await _client
        .from('trips')
        .select()
        .eq('driver_id', driverId)
        .eq('status', 'pending');
    debugPrint('🔔 TripRepository: Found ${response.length} pending requests');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Update trip status
  Future<void> updateTripStatus(String tripId, TripStatus status) async {
    await _client
        .from('trips')
        .update({
          'status': status.toDbString(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', tripId);
  }

  /// Update trip status with payment deadline
  Future<void> updateTripWithPaymentDeadline(
    String tripId,
    TripStatus status,
    DateTime paymentDeadline,
  ) async {
    await _client
        .from('trips')
        .update({
          'status': status.toDbString(),
          'payment_deadline': paymentDeadline.toUtc().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', tripId);
  }

  /// Get trip by ID
  Future<Map<String, dynamic>?> getTrip(String tripId) async {
    return await _client.from('trips').select().eq('id', tripId).maybeSingle();
  }

  /// Get customer's active trip (not completed or cancelled)
  Future<Map<String, dynamic>?> getActiveTrip(String customerId) async {
    final terminalStatuses = [
      'completed',
      'cancelled_by_customer',
      'cancelled_by_driver',
      'rejected',
      'payment_timeout',
    ];

    final response = await _client
        .from('trips')
        .select()
        .eq('customer_id', customerId)
        .not('status', 'in', terminalStatuses)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    return response;
  }

  /// Get customer's trip history
  Future<List<Map<String, dynamic>>> getTripHistory(String userId) async {
    final response = await _client
        .from('trips')
        .select()
        .or('customer_id.eq.$userId,driver_id.eq.$userId')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Update driver online status
  /// Delegates to the same RPC function used by AuthRepository
  Future<void> setDriverOnlineStatus(String userId, bool isOnline) async {
    debugPrint(
      '🔄 TripRepository: Setting driver $userId online status to $isOnline (via RPC)',
    );
    try {
      await _client.rpc(
        'set_driver_online',
        params: {'p_driver_id': userId, 'p_is_online': isOnline},
      );
      debugPrint(
        '✅ TripRepository: Driver online status updated via RPC',
      );
    } catch (rpcError) {
      debugPrint(
        '⚠️ TripRepository: RPC failed ($rpcError), trying direct update...',
      );
      await _client
          .from('profiles')
          .update({
            'is_online': isOnline,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);
    }
  }

  /// تحديث التتبع الحي للسائق
  Future<void> updateDriverLiveLocation({
    required String tripId,
    required String driverId,
    required double lat,
    required double lng,
    required double heading,
  }) async {
    try {
      // نستخدم update مباشر بدلاً من الدالة التي تحتوي على أسماء حالات خاطئة (enRoutePickup بدلاً من en_route_pickup)
      await _client
          .from('trips')
          .update({
            'driver_current_lat': lat,
            'driver_current_lng': lng,
            'driver_heading': heading,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', tripId)
          .eq('driver_id', driverId);
      // debugPrint('📍 Driver location synchronized ($lat, $lng)');
    } catch (e) {
      debugPrint('⚠️ TripRepository: Error updating live location: $e');
    }
  }
}
