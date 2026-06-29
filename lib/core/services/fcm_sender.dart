import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

class FcmSender {
  // Load from environment variable for security.
  // NEVER hardcode this in a public repository!
  // To run locally: flutter run --dart-define=FCM_SERVICE_ACCOUNT_JSON='{...}'
  static const _serviceAccountJson = String.fromEnvironment('FCM_SERVICE_ACCOUNT_JSON');

  static final _scopes = ['https://www.googleapis.com/auth/firebase.messaging'];

  // كاش للتوكن لتسريع الإشعارات
  static String? _cachedAccessToken;
  static DateTime? _tokenExpiry;

  static Future<String?> _getAccessToken() async {
    try {
      if (_serviceAccountJson.isEmpty) {
        debugPrint('⚠️ WARNING: FCM_SERVICE_ACCOUNT_JSON is not set in environment.');
        debugPrint('Push notifications will not work. Please pass it via --dart-define');
        return null;
      }

      // استخدام التوكن المخزن إذا لم ينتهِ
      if (_cachedAccessToken != null &&
          _tokenExpiry != null &&
          DateTime.now().isBefore(_tokenExpiry!)) {
        return _cachedAccessToken;
      }

      final accountCredentials = ServiceAccountCredentials.fromJson(
        _serviceAccountJson,
      );
      final client = http.Client();
      final accessCredentials = await obtainAccessCredentialsViaServiceAccount(
        accountCredentials,
        _scopes,
        client,
      );
      client.close();

      _cachedAccessToken = accessCredentials.accessToken.data;
      // التوكن صالح لـ 60 دقيقة، نجدده بعد 50 دقيقة
      _tokenExpiry = DateTime.now().add(const Duration(minutes: 50));

      return _cachedAccessToken;
    } catch (e) {
      debugPrint('Error getting access token: $e');
      return null;
    }
  }

  static Future<void> sendPushNotification({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    if (fcmToken.isEmpty) return;

    try {
      final accessToken = await _getAccessToken();
      if (accessToken == null) return;

      final url = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/satthaapp/messages:send',
      );

      final payloadData = Map<String, String>.from(data ?? {});
      payloadData['title'] = title;
      payloadData['body'] = body;
      payloadData['is_background_notification'] = 'true';

      final messagePayload = {
        'message': {
          'token': fcmToken,
          'data': payloadData,
          'android': {'priority': 'HIGH'},
          'apns': {
            'payload': {
              'aps': {'content-available': 1},
            },
          },
        },
      };

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(messagePayload),
      );

      if (response.statusCode == 200) {
        debugPrint('Push notification sent successfully');
      } else {
        debugPrint('Failed to send push notification: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error sending push notification: $e');
    }
  }
}
