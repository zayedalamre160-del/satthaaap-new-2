import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants.dart';

/// Secure notification dispatcher.
///
/// IMPORTANT:
/// - No Firebase service-account JSON is stored in the mobile app.
/// - The mobile app only calls a secured Supabase Edge Function.
/// - The Edge Function performs the privileged FCM delivery server-side.
class FcmSender {
  static Uri _functionUri() => Uri.parse(
    '${AppConstants.supabaseUrl}/functions/v1/dispatch-trip-notification',
  );

  static Future<void> sendPushNotification({
    required String driverId,
    required String tripId,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    final session = Supabase.instance.client.auth.currentSession;
    final accessToken = session?.accessToken;

    if (accessToken == null || accessToken.isEmpty) {
      debugPrint('⚠️ Cannot dispatch push notification without a user session');
      return;
    }

    try {
      final response = await http.post(
        _functionUri(),
        headers: {
          'Content-Type': 'application/json',
          'apikey': AppConstants.supabaseAnonKey,
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'driverId': driverId,
          'tripId': tripId,
          'title': title,
          'body': body,
          'data': data ?? <String, String>{},
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('✅ Push notification request dispatched securely');
      } else {
        debugPrint(
          '⚠️ Push notification dispatch failed: ${response.statusCode} ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('❌ Error dispatching secure push notification: $e');
    }
  }
}
