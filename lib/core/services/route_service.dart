import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';
import '../../core/utils/navigation_utils.dart';

/// بيانات المسار المحسوبة
class RouteData {
  final List<LatLng> polylinePoints;
  final String duration;
  final String distance;
  final List<TurnManeuver> maneuvers;

  const RouteData({
    required this.polylinePoints,
    required this.duration,
    required this.distance,
    required this.maneuvers,
  });
}

/// خدمة جلب المسار ووقت الوصول من Google Directions API
class RouteService {
  bool _isFetching = false;
  LatLng? _lastOrigin;

  bool get isFetching => _isFetching;

  /// جلب المسار مع بيانات المناورات (turns)
  Future<RouteData?> fetchRoute({
    required LatLng origin,
    required LatLng destination,
    bool forceRefresh = false,
  }) async {
    if (_isFetching) return null;

    // تخطي إذا لم يتحرك كثيراً (< 50 متر)
    if (!forceRefresh && _lastOrigin != null) {
      final dx = (origin.latitude - _lastOrigin!.latitude).abs();
      final dy = (origin.longitude - _lastOrigin!.longitude).abs();
      if (dx < 0.0005 && dy < 0.0005) return null;
    }

    _isFetching = true;
    _lastOrigin = origin;

    try {
      final apiKey = AppConstants.googleMapsApiKey;
      if (apiKey.isEmpty) return null;

      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=${origin.latitude},${origin.longitude}'
        '&destination=${destination.latitude},${destination.longitude}'
        '&key=$apiKey'
        '&language=ar',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final leg = route['legs'][0];

          final duration = leg['duration']['text'] as String;
          final distance = leg['distance']['text'] as String;

          final encodedPolyline =
              route['overview_polyline']['points'] as String;
          final polylineCoordinates = decodePolyline(encodedPolyline);

          // استخراج المناورات (الانعطافات)
          final maneuvers = _extractManeuvers(leg['steps'] as List);

          return RouteData(
            polylinePoints: polylineCoordinates,
            duration: duration,
            distance: distance,
            maneuvers: maneuvers,
          );
        }
      }
    } catch (e) {
      debugPrint('Route fetch error: $e');
    } finally {
      _isFetching = false;
    }

    return null;
  }

  /// استخراج مناورات الانعطاف من خطوات المسار
  List<TurnManeuver> _extractManeuvers(List steps) {
    final maneuvers = <TurnManeuver>[];

    for (final step in steps) {
      final maneuver = step['maneuver'] as String?;
      if (maneuver == null) continue;

      // فقط الانعطافات (يمين/يسار/يوتيرن)
      if (maneuver.contains('turn') || maneuver.contains('uturn')) {
        final startLoc = step['start_location'];
        if (startLoc != null) {
          final lat = (startLoc['lat'] as num).toDouble();
          final lng = (startLoc['lng'] as num).toDouble();
          final instruction = _stripHtml(
            step['html_instructions'] as String? ?? '',
          );

          maneuvers.add(TurnManeuver(
            position: LatLng(lat, lng),
            maneuver: maneuver,
            instruction: instruction,
          ));
        }
      }
    }

    return maneuvers;
  }

  /// إزالة HTML من التعليمات
  String _stripHtml(String html) {
    return html.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  /// إعادة تعيين الأصل المخزن لإجبار تحديث المسار
  void resetOrigin() {
    _lastOrigin = null;
  }

  /// فك تشفير خط مسار Google المشفر (Encoded Polyline)
  static List<LatLng> decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }
}
