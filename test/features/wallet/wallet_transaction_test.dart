import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/features/wallet/wallet_repository.dart';

void main() {
  group('WalletTransaction', () {
    final sampleJson = {
      'id': 'tx-123',
      'user_id': 'user-456',
      'amount': 150.50,
      'type': 'credit',
      'description': 'إضافة رصيد',
      'trip_id': 'trip-789',
      'created_at': '2026-01-15T10:30:00.000Z',
    };

    group('fromJson', () {
      test('parses all fields correctly', () {
        final tx = WalletTransaction.fromJson(sampleJson);

        expect(tx.id, 'tx-123');
        expect(tx.userId, 'user-456');
        expect(tx.amount, 150.50);
        expect(tx.type, 'credit');
        expect(tx.description, 'إضافة رصيد');
        expect(tx.tripId, 'trip-789');
        expect(tx.createdAt, DateTime.parse('2026-01-15T10:30:00.000Z'));
      });

      test('handles null trip_id', () {
        final json = Map<String, dynamic>.from(sampleJson);
        json.remove('trip_id');
        final tx = WalletTransaction.fromJson(json);
        expect(tx.tripId, isNull);
      });

      test('handles null description', () {
        final json = Map<String, dynamic>.from(sampleJson);
        json['description'] = null;
        final tx = WalletTransaction.fromJson(json);
        expect(tx.description, '');
      });

      test('handles integer amount', () {
        final json = Map<String, dynamic>.from(sampleJson);
        json['amount'] = 200;
        final tx = WalletTransaction.fromJson(json);
        expect(tx.amount, 200.0);
      });
    });

    group('toJson', () {
      test('roundtrip preserves data', () {
        final tx = WalletTransaction.fromJson(sampleJson);
        final json = tx.toJson();

        expect(json['id'], 'tx-123');
        expect(json['user_id'], 'user-456');
        expect(json['amount'], 150.50);
        expect(json['type'], 'credit');
      });
    });

    group('computed properties', () {
      test('isCredit returns true for credit type', () {
        final tx = WalletTransaction.fromJson(sampleJson);
        expect(tx.isCredit, isTrue);
        expect(tx.isDebit, isFalse);
      });

      test('isDebit returns true for debit type', () {
        final json = Map<String, dynamic>.from(sampleJson);
        json['type'] = 'debit';
        final tx = WalletTransaction.fromJson(json);
        expect(tx.isDebit, isTrue);
        expect(tx.isCredit, isFalse);
      });
    });
  });
}
