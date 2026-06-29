import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/features/auth/auth_controller.dart';
import 'package:satthaapp3/core/enums/user_role.dart';

void main() {
  group('AuthState', () {
    test('default values are correct', () {
      final state = AuthState();
      expect(state.isLoading, false);
      expect(state.isAuthenticated, false);
      expect(state.isInitialized, false);
      expect(state.userRole, isNull);
      expect(state.profile, isNull);
      expect(state.error, isNull);
    });

    group('copyWith', () {
      test('copies with isLoading', () {
        final state = AuthState();
        final updated = state.copyWith(isLoading: true);
        expect(updated.isLoading, true);
        expect(updated.isAuthenticated, false); // unchanged
      });

      test('copies with isAuthenticated', () {
        final state = AuthState();
        final updated = state.copyWith(isAuthenticated: true);
        expect(updated.isAuthenticated, true);
        expect(updated.isLoading, false); // unchanged
      });

      test('copies with isInitialized', () {
        final state = AuthState();
        final updated = state.copyWith(isInitialized: true);
        expect(updated.isInitialized, true);
      });

      test('copies with userRole', () {
        final state = AuthState();
        final updated = state.copyWith(userRole: UserRole.driver);
        expect(updated.userRole, UserRole.driver);
      });

      test('copies with profile', () {
        final state = AuthState();
        final profile = {'full_name': 'Test User', 'role': 'customer'};
        final updated = state.copyWith(profile: profile);
        expect(updated.profile, profile);
        expect(updated.profile?['full_name'], 'Test User');
      });

      test('copies with error', () {
        final state = AuthState();
        final updated = state.copyWith(error: 'Something went wrong');
        expect(updated.error, 'Something went wrong');
      });

      test('preserves existing values when not overridden', () {
        final state = AuthState(
          isLoading: true,
          isAuthenticated: true,
          isInitialized: true,
          userRole: UserRole.admin,
          profile: {'full_name': 'Admin'},
          error: 'test error',
        );

        final updated = state.copyWith(isLoading: false);

        expect(updated.isLoading, false); // changed
        expect(updated.isAuthenticated, true); // preserved
        expect(updated.isInitialized, true); // preserved
        expect(updated.userRole, UserRole.admin); // preserved
        expect(updated.profile?['full_name'], 'Admin'); // preserved
        // error is intentionally cleared when not passed (by design)
        expect(updated.error, isNull);
      });

      test('multiple copyWith calls chain correctly', () {
        final state = AuthState()
            .copyWith(isLoading: true)
            .copyWith(isAuthenticated: true)
            .copyWith(userRole: UserRole.customer)
            .copyWith(isLoading: false);

        expect(state.isLoading, false);
        expect(state.isAuthenticated, true);
        expect(state.userRole, UserRole.customer);
      });
    });

    test('all UserRole values can be set in AuthState', () {
      for (final role in UserRole.values) {
        final state = AuthState(userRole: role);
        expect(state.userRole, role);
      }
    });
  });
}
