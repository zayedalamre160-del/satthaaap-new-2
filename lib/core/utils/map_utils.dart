import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// أدوات مساعدة لخرائط Google Maps
class MapUtils {
  /// تحريك الكاميرا بأنيميشن سلس مع zoom مناسب
  static Future<void> animateCamera(
    GoogleMapController controller, {
    required LatLng target,
    double zoom = 15.0,
    int durationMs = 800,
    double tilt = 0,
    double bearing = 0,
  }) async {
    try {
      await controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: target,
            zoom: zoom,
            tilt: tilt,
            bearing: bearing,
          ),
        ),
      );
    } catch (e) {
      debugPrint('MapUtils: animateCamera error: $e');
    }
  }

  /// تحريك الكاميرا لتشمل نقطتين (pickup و dropoff)
  static Future<void> animateToBounds(
    GoogleMapController controller, {
    required LatLng southwest,
    required LatLng northeast,
    double padding = 80.0,
  }) async {
    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(southwest: southwest, northeast: northeast),
          padding,
        ),
      );
    } catch (e) {
      debugPrint('MapUtils: animateToBounds error: $e');
    }
  }

  /// تحريك الكاميرا لتتبع حركة السائق بأنيميشن انسيابي
  /// يستخدم zoom أقرب وتأثير إمالة لشعور ثلاثي الأبعاد
  static Future<void> animateToDriverLocation(
    GoogleMapController controller, {
    required LatLng driverLocation,
    double bearing = 0,
  }) async {
    try {
      await controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: driverLocation,
            zoom: 16.5,
            tilt: 45, // إمالة لتأثير 3D
            bearing: bearing,
          ),
        ),
      );
    } catch (e) {
      debugPrint('MapUtils: animateToDriverLocation error: $e');
    }
  }

  /// أنيميشن zoom in تدريجي
  static Future<void> smoothZoomIn(
    GoogleMapController controller, {
    required LatLng target,
    double startZoom = 10,
    double endZoom = 16,
    int steps = 3,
  }) async {
    final zoomStep = (endZoom - startZoom) / steps;
    for (int i = 0; i <= steps; i++) {
      final currentZoom = startZoom + (zoomStep * i);
      await controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: target, zoom: currentZoom),
        ),
      );
      if (i < steps) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
  }

  // ═══════════════════════════════════════════════
  // Dark Map Style - تنسيق الخريطة للوضع الداكن
  // ═══════════════════════════════════════════════

  static const String darkMapStyle = '''
[
  {
    "elementType": "geometry",
    "stylers": [{"color": "#1d2c4d"}]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#8ec3b9"}]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#1a3646"}]
  },
  {
    "featureType": "administrative.country",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#4b6878"}]
  },
  {
    "featureType": "administrative.land_parcel",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#64779e"}]
  },
  {
    "featureType": "administrative.province",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#4b6878"}]
  },
  {
    "featureType": "landscape.man_made",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#334e87"}]
  },
  {
    "featureType": "landscape.natural",
    "elementType": "geometry",
    "stylers": [{"color": "#023e58"}]
  },
  {
    "featureType": "poi",
    "elementType": "geometry",
    "stylers": [{"color": "#283d6a"}]
  },
  {
    "featureType": "poi",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#6f9ba5"}]
  },
  {
    "featureType": "poi",
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#1d2c4d"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "geometry.fill",
    "stylers": [{"color": "#023e58"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#3C7680"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry",
    "stylers": [{"color": "#304a7d"}]
  },
  {
    "featureType": "road",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#98a5be"}]
  },
  {
    "featureType": "road",
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#1d2c4d"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry",
    "stylers": [{"color": "#2c6675"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#255763"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#b0d5ce"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#023e58"}]
  },
  {
    "featureType": "transit",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#98a5be"}]
  },
  {
    "featureType": "transit",
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#1d2c4d"}]
  },
  {
    "featureType": "transit.line",
    "elementType": "geometry.fill",
    "stylers": [{"color": "#283d6a"}]
  },
  {
    "featureType": "transit.station",
    "elementType": "geometry",
    "stylers": [{"color": "#3a4762"}]
  },
  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [{"color": "#0e1626"}]
  },
  {
    "featureType": "water",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#4e6d70"}]
  }
]
''';

  /// إرجاع التنسيق المناسب حسب الثيم
  static String? getMapStyle(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? darkMapStyle : null;
  }
}
