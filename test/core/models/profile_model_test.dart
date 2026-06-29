import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/core/models/profile_model.dart';
import 'package:satthaapp3/core/enums/user_role.dart';

void main() {
  group('Profile', () {
    final sampleJson = {
      'id': 'user-123',
      'full_name': 'أحمد محمد',
      'phone': '+971501234567',
      'role': 'driver',
      'avatar_url': 'https://example.com/avatar.jpg',
      'is_online': true,
      'lat': 24.4539,
      'lng': 54.3773,
      'vehicle_type': 'سيارة صالون 🚗',
      'vehicle_plate': 'ABC-1234',
      'wallet_balance': 250.50,
      'average_rating': 4.8,
      'total_trips': 42,
      'created_at': '2026-01-01T00:00:00.000Z',
      'updated_at': '2026-02-01T00:00:00.000Z',
    };

    group('fromJson', () {
      test('parses all fields correctly', () {
        final profile = Profile.fromJson(sampleJson);

        expect(profile.id, 'user-123');
        expect(profile.fullName, 'أحمد محمد');
        expect(profile.phone, '+971501234567');
        expect(profile.role, UserRole.driver);
        expect(profile.isOnline, isTrue);
        expect(profile.lat, 24.4539);
        expect(profile.lng, 54.3773);
        expect(profile.vehicleType, 'سيارة صالون 🚗');
        expect(profile.vehiclePlate, 'ABC-1234');
        expect(profile.walletBalance, 250.50);
        expect(profile.rating, 4.8);
        expect(profile.totalTrips, 42);
      });

      test('handles missing optional fields with defaults', () {
        final minimalJson = {'id': 'user-1', 'role': 'customer'};

        final profile = Profile.fromJson(minimalJson);

        expect(profile.fullName, isNull);
        expect(profile.phone, isNull);
        expect(profile.isOnline, isFalse);
        expect(profile.walletBalance, 0.0);
        expect(profile.lat, isNull);
        expect(profile.vehicleType, isNull);
      });

      test('defaults to customer role when role is missing', () {
        final json = {'id': 'user-1'};
        final profile = Profile.fromJson(json);
        expect(profile.role, UserRole.customer);
      });
    });

    group('toJson', () {
      test('roundtrip preserves required data', () {
        final profile = Profile.fromJson(sampleJson);
        final json = profile.toJson();

        expect(json['id'], 'user-123');
        expect(json['role'], 'driver');
        expect(json['wallet_balance'], 250.50);
        expect(json['is_online'], isTrue);
      });

      test('omits null optional fields', () {
        final minimalJson = {'id': 'user-1', 'role': 'customer'};
        final profile = Profile.fromJson(minimalJson);
        final json = profile.toJson();

        expect(json.containsKey('full_name'), isFalse);
        expect(json.containsKey('phone'), isFalse);
        expect(json.containsKey('vehicle_type'), isFalse);
      });
    });

    group('copyWith', () {
      test('creates copy with modified fields', () {
        final profile = Profile.fromJson(sampleJson);
        final modified = profile.copyWith(
          isOnline: false,
          walletBalance: 300.0,
        );

        expect(modified.isOnline, isFalse);
        expect(modified.walletBalance, 300.0);
        expect(modified.id, profile.id); // unchanged
        expect(modified.fullName, profile.fullName); // unchanged
      });
    });

    group('computed properties', () {
      test('isDriver returns true for drivers', () {
        final profile = Profile.fromJson(sampleJson);
        expect(profile.isDriver, isTrue);
        expect(profile.isCustomer, isFalse);
      });

      test('isCustomer returns true for customers', () {
        final profile = Profile.fromJson({'id': 'user-1', 'role': 'customer'});
        expect(profile.isCustomer, isTrue);
        expect(profile.isDriver, isFalse);
      });
    });

    group('equality', () {
      test('profiles with same id are equal', () {
        final p1 = Profile.fromJson(sampleJson);
        final p2 = Profile.fromJson(sampleJson);
        expect(p1, equals(p2));
      });

      test('profiles with different ids are not equal', () {
        final json2 = Map<String, dynamic>.from(sampleJson);
        json2['id'] = 'user-different';
        final p1 = Profile.fromJson(sampleJson);
        final p2 = Profile.fromJson(json2);
        expect(p1, isNot(equals(p2)));
      });
    });
  });
}
