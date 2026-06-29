import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/features/wallet/wallet_controller.dart';
import 'package:satthaapp3/features/wallet/wallet_repository.dart';

void main() {
  group('WalletState', () {
    test('default values are correct', () {
      const state = WalletState();
      expect(state.balance, 0.0);
      expect(state.transactions, isEmpty);
      expect(state.isLoading, false);
      expect(state.error, isNull);
    });

    group('copyWith', () {
      test('copies with balance', () {
        const state = WalletState();
        final updated = state.copyWith(balance: 150.0);
        expect(updated.balance, 150.0);
        expect(updated.isLoading, false); // unchanged
      });

      test('copies with isLoading', () {
        const state = WalletState();
        final updated = state.copyWith(isLoading: true);
        expect(updated.isLoading, true);
        expect(updated.balance, 0.0); // unchanged
      });

      test('copies with error', () {
        const state = WalletState();
        final updated = state.copyWith(error: 'Network error');
        expect(updated.error, 'Network error');
      });

      test('error is cleared on new copyWith without error', () {
        const state = WalletState(error: 'Previous error');
        final updated = state.copyWith(isLoading: true);
        // WalletState.copyWith uses `error` parameter directly (not ?? this.error)
        // so not passing error clears it
        expect(updated.error, isNull);
      });

      test('copies with transactions', () {
        const state = WalletState();
        final txList = [
          WalletTransaction(
            id: '1',
            userId: 'user_1',
            amount: 100,
            type: 'credit',
            description: 'إضافة رصيد',
            createdAt: DateTime(2026, 3, 1),
          ),
        ];
        final updated = state.copyWith(transactions: txList);
        expect(updated.transactions.length, 1);
        expect(updated.transactions[0].amount, 100);
      });

      test('preserves existing values when not overridden', () {
        final state = WalletState(balance: 500.0, isLoading: false);

        final updated = state.copyWith(isLoading: true);

        expect(updated.balance, 500.0); // preserved
        expect(updated.isLoading, true); // changed
      });
    });

    test('WalletTransaction properties', () {
      final tx = WalletTransaction(
        id: 'tx_123',
        userId: 'user_456',
        amount: 250.0,
        type: 'debit',
        description: 'دفع رحلة',
        createdAt: DateTime(2026, 3, 5, 10, 30),
      );

      expect(tx.id, 'tx_123');
      expect(tx.amount, 250.0);
      expect(tx.type, 'debit');
      expect(tx.description, 'دفع رحلة');
      expect(tx.createdAt.year, 2026);
      expect(tx.createdAt.month, 3);
    });
  });
}
