// App-wide constants for Hala Sattha

class AppConstants {
  // Supabase
  // Note: Pass these via --dart-define during build
  // example: flutter run --dart-define=SUPABASE_URL='your_url' --dart-define=SUPABASE_ANON_KEY='your_key'
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  // Google Maps
  // example: flutter run --dart-define=GOOGLE_MAPS_API_KEY='your_key'
  static const String googleMapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

  // Timers
  static const int driverResponseTimeoutSeconds = 60; // 60 ثانية للسائق
  static const int paymentTimeoutMinutes = 10; // 10 دقائق للدفع

  // Default Location (Abu Dhabi)
  static const double defaultLat = 24.4539;
  static const double defaultLng = 54.3773;
}
