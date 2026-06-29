// App-wide constants for Discovery Towing

class AppConstants {
  // Supabase
  // Pass these via --dart-define during build.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  // Google Maps
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
  );

  // Operational flags
  static const bool enableDemoLogins = bool.fromEnvironment(
    'ENABLE_DEMO_LOGINS',
    defaultValue: false,
  );
  static const String demoCustomerEmail = String.fromEnvironment(
    'DEMO_CUSTOMER_EMAIL',
  );
  static const String demoDriverEmail = String.fromEnvironment(
    'DEMO_DRIVER_EMAIL',
  );
  static const String demoLoginPassword = String.fromEnvironment(
    'DEMO_LOGIN_PASSWORD',
  );

  // Support / contact
  // Store as digits only in E.164 style without the leading +, e.g. 971501234567.
  static const String supportWhatsappNumber = String.fromEnvironment(
    'SUPPORT_WHATSAPP_NUMBER',
  );

  static bool get hasGoogleMapsKey => googleMapsApiKey.trim().isNotEmpty;
  static bool get hasSupportWhatsapp => supportWhatsappNumber.trim().isNotEmpty;
  static bool get canShowDemoLogins =>
      enableDemoLogins &&
      demoCustomerEmail.trim().isNotEmpty &&
      demoDriverEmail.trim().isNotEmpty &&
      demoLoginPassword.trim().isNotEmpty;

  static Uri? buildSupportWhatsappUri(String message) {
    final number = supportWhatsappNumber.trim();
    if (number.isEmpty) return null;

    return Uri.https('wa.me', '/$number', {'text': message});
  }

  // Timers
  static const int driverResponseTimeoutSeconds = 60;
  static const int paymentTimeoutMinutes = 10;

  // Default Location (Abu Dhabi)
  static const double defaultLat = 24.4539;
  static const double defaultLng = 54.3773;
}
