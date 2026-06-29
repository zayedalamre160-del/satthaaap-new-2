import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/core/enums/user_role.dart';

void main() {
  group('UserRole', () {
    group('fromString', () {
      test('returns admin for "admin"', () {
        expect(UserRole.fromString('admin'), UserRole.admin);
      });

      test('returns driver for "driver"', () {
        expect(UserRole.fromString('driver'), UserRole.driver);
      });

      test('returns customer for "customer"', () {
        expect(UserRole.fromString('customer'), UserRole.customer);
      });

      test('returns customer for unknown role', () {
        expect(UserRole.fromString('unknown'), UserRole.customer);
        expect(UserRole.fromString(''), UserRole.customer);
        expect(UserRole.fromString('moderator'), UserRole.customer);
      });
    });

    group('toDbString', () {
      test('converts all enum values correctly', () {
        expect(UserRole.customer.toDbString(), 'customer');
        expect(UserRole.driver.toDbString(), 'driver');
        expect(UserRole.admin.toDbString(), 'admin');
      });

      test('roundtrip fromString -> toDbString preserves value', () {
        for (final role in UserRole.values) {
          final dbString = role.toDbString();
          final roundtrip = UserRole.fromString(dbString);
          expect(roundtrip, role);
        }
      });
    });
  });
}
