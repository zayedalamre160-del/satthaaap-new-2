import 'package:supabase_flutter/supabase_flutter.dart';
import 'constants.dart';

/// Admin authentication service for testing purposes.
/// WARNING: This should ONLY be used in development/testing environments.
/// In production, admin operations should be performed server-side.
class AdminAuthService {
  // Service role key loaded from --dart-define (NEVER hardcode in production)
  static const String _serviceRoleKey = String.fromEnvironment(
    'SUPABASE_SERVICE_ROLE_KEY',
    defaultValue: '',
  );

  final SupabaseClient _adminClient;

  AdminAuthService()
    : _adminClient = SupabaseClient(AppConstants.supabaseUrl, _serviceRoleKey);

  Future<void> createTestUser({
    required String email,
    required String password,
    required String role,
    required String name,
    required String phone,
  }) async {
    if (_serviceRoleKey.isEmpty) {
      throw Exception(
        'SUPABASE_SERVICE_ROLE_KEY not provided. '
        'Pass it via --dart-define=SUPABASE_SERVICE_ROLE_KEY=your_key',
      );
    }

    // 1. Admin Create User (Auto confirms email)
    final response = await _adminClient.auth.admin.createUser(
      AdminUserAttributes(
        email: email,
        password: password,
        emailConfirm: true, // Force confirm
        userMetadata: {'full_name': name, 'role': role},
      ),
    );

    if (response.user != null) {
      // 2. Create Profile
      // We can insert directly because service role bypasses RLS
      await _adminClient.from('profiles').insert({
        'id': response.user!.id,
        'full_name': name,
        'role': role,
        'phone': phone,
      });
    }
  }
}
