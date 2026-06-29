/// Legacy admin auth helper.
///
/// This file is intentionally kept as a stub to avoid keeping privileged
/// credentials in the mobile application.
///
/// Any admin-user creation or privileged management must happen server-side
/// through secure Supabase Edge Functions or the Supabase dashboard.
class AdminAuthService {
  Future<void> createTestUser({
    required String email,
    required String password,
    required String role,
    required String name,
    required String phone,
  }) {
    throw UnsupportedError(
      'AdminAuthService has been disabled for security reasons. '
      'Use a secure backend or Supabase dashboard for privileged operations.',
    );
  }
}
