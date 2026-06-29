import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/core/models/trip_model.dart';
import 'package:satthaapp3/core/enums/trip_status.dart';

void main() {
  group('Trip', () {
    final sampleJson = {
      'id': 'trip-123',
      'customer_id': 'cust-456',
      'driver_id': 'drv-789',
      'pickup_lat': 24.4539,
      'pickup_lng': 54.3773,
      'dropoff_lat': 24.5000,
      'dropoff_lng': 54.4000,
      'car_type': 'salon',
      'price': 150.0,
      'status': 'paid',
      'customer_vehicle_plate': 'ABC-1234',
      'customer_vehicle_model': 'Toyota Camry',
      'driver_response_deadline': '2026-01-01T12:00:00.000Z',
      'payment_deadline': '2026-01-01T12:10:00.000Z',
      'driver_current_lat': 24.4600,
      'driver_current_lng': 54.3800,
      'driver_heading': 45.0,
      'customer_rating': 5,
      'customer_comment': 'Great service!',
      'created_at': '2026-01-01T11:50:00.000Z',
      'updated_at': '2026-01-01T12:05:00.000Z',
    };

    group('fromJson', () {
      test('parses all fields correctly', () {
        final trip = Trip.fromJson(sampleJson);

        expect(trip.id, 'trip-123');
        expect(trip.customerId, 'cust-456');
        expect(trip.driverId, 'drv-789');
        expect(trip.pickupLat, 24.4539);
        expect(trip.pickupLng, 54.3773);
        expect(trip.dropoffLat, 24.5000);
        expect(trip.dropoffLng, 54.4000);
        expect(trip.carType, 'salon');
        expect(trip.price, 150.0);
        expect(trip.status, TripStatus.paid);
        expect(trip.customerVehiclePlate, 'ABC-1234');
        expect(trip.customerVehicleModel, 'Toyota Camry');
        expect(trip.driverCurrentLat, 24.46);
        expect(trip.driverCurrentLng, 54.38);
        expect(trip.driverHeading, 45.0);
        expect(trip.driverRating, 5);
        expect(trip.ratingComment, 'Great service!');
      });

      test('handles missing optional fields', () {
        final minimalJson = {
          'id': 'trip-1',
          'customer_id': 'c1',
          'driver_id': 'd1',
          'pickup_lat': 24.0,
          'pickup_lng': 54.0,
          'dropoff_lat': 25.0,
          'dropoff_lng': 55.0,
          'car_type': 'sedan',
          'price': 100,
          'status': 'pending',
          'created_at': '2026-01-01T00:00:00.000Z',
        };

        final trip = Trip.fromJson(minimalJson);

        expect(trip.customerVehiclePlate, isNull);
        expect(trip.customerVehicleModel, isNull);
        expect(trip.driverResponseDeadline, isNull);
        expect(trip.paymentDeadline, isNull);
        expect(trip.driverCurrentLat, isNull);
        expect(trip.driverCurrentLng, isNull);
        expect(trip.driverHeading, isNull);
        expect(trip.driverRating, isNull);
        expect(trip.ratingComment, isNull);
      });

      test('handles integer price values', () {
        final json = Map<String, dynamic>.from(sampleJson);
        json['price'] = 200; // int instead of double
        final trip = Trip.fromJson(json);
        expect(trip.price, 200.0);
      });
    });

    group('toJson', () {
      test('roundtrip fromJson -> toJson preserves data', () {
        final trip = Trip.fromJson(sampleJson);
        final json = trip.toJson();

        expect(json['id'], sampleJson['id']);
        expect(json['customer_id'], sampleJson['customer_id']);
        expect(json['driver_id'], sampleJson['driver_id']);
        expect(json['status'], 'paid');
        expect(json['price'], sampleJson['price']);
      });

      test('omits null optional fields', () {
        final minimalJson = {
          'id': 'trip-1',
          'customer_id': 'c1',
          'driver_id': 'd1',
          'pickup_lat': 24.0,
          'pickup_lng': 54.0,
          'dropoff_lat': 25.0,
          'dropoff_lng': 55.0,
          'car_type': 'sedan',
          'price': 100.0,
          'status': 'pending',
          'created_at': '2026-01-01T00:00:00.000Z',
        };

        final trip = Trip.fromJson(minimalJson);
        final json = trip.toJson();

        expect(json.containsKey('customer_vehicle_plate'), isFalse);
        expect(json.containsKey('driver_current_lat'), isFalse);
        expect(json.containsKey('driver_rating'), isFalse);
      });
    });

    group('copyWith', () {
      test('creates copy with modified fields', () {
        final trip = Trip.fromJson(sampleJson);
        final modified = trip.copyWith(
          status: TripStatus.completed,
          price: 200.0,
        );

        expect(modified.status, TripStatus.completed);
        expect(modified.price, 200.0);
        expect(modified.id, trip.id); // unchanged
        expect(modified.customerId, trip.customerId); // unchanged
      });
    });

    group('computed properties', () {
      test('pickupLatLng returns correct LatLng', () {
        final trip = Trip.fromJson(sampleJson);
        expect(trip.pickupLatLng.latitude, 24.4539);
        expect(trip.pickupLatLng.longitude, 54.3773);
      });

      test('driverCurrentLatLng returns LatLng when available', () {
        final trip = Trip.fromJson(sampleJson);
        expect(trip.driverCurrentLatLng, isNotNull);
        expect(trip.driverCurrentLatLng!.latitude, 24.46);
      });

      test('driverCurrentLatLng returns null when missing', () {
        final minimalJson = {
          'id': 'trip-1',
          'customer_id': 'c1',
          'driver_id': 'd1',
          'pickup_lat': 24.0,
          'pickup_lng': 54.0,
          'dropoff_lat': 25.0,
          'dropoff_lng': 55.0,
          'car_type': 'sedan',
          'price': 100.0,
          'status': 'pending',
          'created_at': '2026-01-01T00:00:00.000Z',
        };
        final trip = Trip.fromJson(minimalJson);
        expect(trip.driverCurrentLatLng, isNull);
      });
    });

    group('equality', () {
      test('trips with same id are equal', () {
        final trip1 = Trip.fromJson(sampleJson);
        final trip2 = Trip.fromJson(sampleJson);
        expect(trip1, equals(trip2));
      });

      test('trips with different ids are not equal', () {
        final json2 = Map<String, dynamic>.from(sampleJson);
        json2['id'] = 'trip-different';
        final trip1 = Trip.fromJson(sampleJson);
        final trip2 = Trip.fromJson(json2);
        expect(trip1, isNot(equals(trip2)));
      });
    });
  });
}
