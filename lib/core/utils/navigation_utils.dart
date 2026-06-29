import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// أدوات الملاحة - Kalman Filter, Heading Smoothing, Arrow Icon, Turn Maneuvers
class NavigationUtils {
  NavigationUtils._();

  // ═══════════════════════════════════════════════
  // حساب نقطة مزاحة (Geodesic offset)
  // ═══════════════════════════════════════════════

  /// حساب نقطة مزاحة من موقع معين بمسافة واتجاه
  static LatLng offsetLatLng(
    double lat,
    double lng,
    double bearing,
    double distanceMeters,
  ) {
    const earthRadius = 6371000.0;
    final bearingRad = bearing * math.pi / 180.0;
    final latRad = lat * math.pi / 180.0;
    final lngRad = lng * math.pi / 180.0;
    final angularDist = distanceMeters / earthRadius;

    final newLatRad = math.asin(
      math.sin(latRad) * math.cos(angularDist) +
          math.cos(latRad) * math.sin(angularDist) * math.cos(bearingRad),
    );
    final newLngRad =
        lngRad +
        math.atan2(
          math.sin(bearingRad) * math.sin(angularDist) * math.cos(latRad),
          math.cos(angularDist) - math.sin(latRad) * math.sin(newLatRad),
        );

    return LatLng(newLatRad * 180.0 / math.pi, newLngRad * 180.0 / math.pi);
  }

  // ═══════════════════════════════════════════════
  // حساب الاتجاه بين نقطتين
  // ═══════════════════════════════════════════════

  /// حساب الاتجاه (bearing) بين نقطتين
  static double bearingBetween(LatLng from, LatLng to) {
    final lat1 = from.latitude * math.pi / 180;
    final lat2 = to.latitude * math.pi / 180;
    final dLng = (to.longitude - from.longitude) * math.pi / 180;

    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);

    double bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }

  // ═══════════════════════════════════════════════
  // إنشاء سهم ملاحة احترافي مثل Google Maps
  // ═══════════════════════════════════════════════

  /// إنشاء سهم ملاحة مخصص عالي الجودة مثل Google Maps
  static Future<BitmapDescriptor?> createNavArrowIcon() async {
    try {
      const double size = 96;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size, size));

      final center = Offset(size / 2, size / 2);

      // 1. ظل خارجي ناعم
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      final shadowPath = Path();
      shadowPath.moveTo(center.dx, size * 0.08 + 3);
      shadowPath.lineTo(size * 0.80, size * 0.75 + 3);
      shadowPath.lineTo(center.dx, size * 0.55 + 3);
      shadowPath.lineTo(size * 0.20, size * 0.75 + 3);
      shadowPath.close();
      canvas.drawPath(shadowPath, shadowPaint);

      // 2. الدائرة الخلفية البيضاء (هالة)
      final haloPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, size * 0.42, haloPaint);

      // 3. السهم الأساسي مع gradient
      final arrowPath = Path();
      arrowPath.moveTo(center.dx, size * 0.10); // رأس السهم (أعلى)
      arrowPath.lineTo(size * 0.78, size * 0.72); // الزاوية اليمنى
      arrowPath.quadraticBezierTo(
        center.dx, size * 0.60, // نقطة التحكم للمنحنى السفلي
        size * 0.22, size * 0.72, // الزاوية اليسرى
      );
      arrowPath.close();

      // تطبيق gradient على السهم
      final arrowPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF4285F4), // أزرق Google
            Color(0xFF1A73E8), // أزرق أغمق
          ],
        ).createShader(Rect.fromLTWH(0, size * 0.10, size, size * 0.65))
        ..style = PaintingStyle.fill;
      canvas.drawPath(arrowPath, arrowPaint);

      // 4. حافة بيضاء حول السهم
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(arrowPath, borderPaint);

      // 5. نقطة بيضاء صغيرة في المنتصف (مثل Google Maps)
      final dotPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(center.dx, size * 0.42),
        size * 0.06,
        dotPaint,
      );

      final img = await recorder.endRecording().toImage(
        size.toInt(),
        size.toInt(),
      );
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        // نستخدم fromBytes لأنها أكثر موثوقية على أجهزة الأندرويد من bytes
        // ignore: deprecated_member_use
        return BitmapDescriptor.fromBytes(byteData.buffer.asUint8List());
      }
    } catch (e) {
      debugPrint('⚠️ Error creating nav arrow icon: $e');
    }
    return null;
  }

  // ═══════════════════════════════════════════════
  // إنشاء مؤشرات الانعطاف على المسار
  // ═══════════════════════════════════════════════

  /// إنشاء أيقونة الانعطاف يمين
  static Future<BitmapDescriptor?> createTurnIcon(String maneuver) async {
    try {
      const double size = 40;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size, size));
      final center = Offset(size / 2, size / 2);

      // خلفية بيضاء مستديرة
      final bgPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, size * 0.45, bgPaint);

      // حدود
      final borderPaint = Paint()
        ..color = Colors.grey.shade400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(center, size * 0.45, borderPaint);

      // رسم سهم الانعطاف
      final arrowPaint = Paint()
        ..color = const Color(0xFF1A73E8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final arrowPath = Path();

      if (maneuver.contains('right')) {
        // سهم يمين ↱
        arrowPath.moveTo(size * 0.25, size * 0.70);
        arrowPath.lineTo(size * 0.25, size * 0.40);
        arrowPath.lineTo(size * 0.65, size * 0.40);
        // رأس السهم
        canvas.drawPath(arrowPath, arrowPaint);
        final headPath = Path();
        headPath.moveTo(size * 0.50, size * 0.25);
        headPath.lineTo(size * 0.65, size * 0.40);
        headPath.lineTo(size * 0.50, size * 0.55);
        canvas.drawPath(headPath, arrowPaint);
      } else if (maneuver.contains('left')) {
        // سهم يسار ↰
        arrowPath.moveTo(size * 0.75, size * 0.70);
        arrowPath.lineTo(size * 0.75, size * 0.40);
        arrowPath.lineTo(size * 0.35, size * 0.40);
        canvas.drawPath(arrowPath, arrowPaint);
        final headPath = Path();
        headPath.moveTo(size * 0.50, size * 0.25);
        headPath.lineTo(size * 0.35, size * 0.40);
        headPath.lineTo(size * 0.50, size * 0.55);
        canvas.drawPath(headPath, arrowPaint);
      } else if (maneuver.contains('uturn')) {
        // U-turn
        arrowPath.moveTo(size * 0.60, size * 0.70);
        arrowPath.lineTo(size * 0.60, size * 0.35);
        arrowPath.arcToPoint(
          Offset(size * 0.40, size * 0.35),
          radius: Radius.circular(size * 0.10),
        );
        arrowPath.lineTo(size * 0.40, size * 0.55);
        canvas.drawPath(arrowPath, arrowPaint);
        final headPath = Path();
        headPath.moveTo(size * 0.25, size * 0.42);
        headPath.lineTo(size * 0.40, size * 0.55);
        headPath.lineTo(size * 0.55, size * 0.42);
        canvas.drawPath(headPath, arrowPaint);
      } else {
        // مستقيم ↑
        arrowPath.moveTo(center.dx, size * 0.70);
        arrowPath.lineTo(center.dx, size * 0.25);
        canvas.drawPath(arrowPath, arrowPaint);
        final headPath = Path();
        headPath.moveTo(size * 0.35, size * 0.38);
        headPath.lineTo(center.dx, size * 0.25);
        headPath.lineTo(size * 0.65, size * 0.38);
        canvas.drawPath(headPath, arrowPaint);
      }

      final img = await recorder.endRecording().toImage(
        size.toInt(),
        size.toInt(),
      );
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        // ignore: deprecated_member_use
        return BitmapDescriptor.fromBytes(byteData.buffer.asUint8List());
      }
    } catch (e) {
      debugPrint('⚠️ Error creating turn icon: $e');
    }
    return null;
  }
}

// ═══════════════════════════════════════════════
// Kalman Filter بسيط لتنعيم GPS
// ═══════════════════════════════════════════════

class SimpleKalmanFilter {
  double _estimate;
  double _errorEstimate;
  final double _errorMeasure;
  final double _q; // process noise

  SimpleKalmanFilter({
    required double initialEstimate,
    double errorEstimate = 1.0,
    double errorMeasure = 3.0,
    double q = 0.01,
  })  : _estimate = initialEstimate,
        _errorEstimate = errorEstimate,
        _errorMeasure = errorMeasure,
        _q = q;

  double filter(double measurement) {
    _errorEstimate += _q;
    final kalmanGain = _errorEstimate / (_errorEstimate + _errorMeasure);
    _estimate = _estimate + kalmanGain * (measurement - _estimate);
    _errorEstimate = (1 - kalmanGain) * _errorEstimate;
    return _estimate;
  }

  void reset(double value) {
    _estimate = value;
    _errorEstimate = 1.0;
  }
}

// ═══════════════════════════════════════════════
// Heading Smoothing Buffer
// ═══════════════════════════════════════════════

class HeadingSmoother {
  final List<double> _buffer = [];
  final int bufferSize;

  HeadingSmoother({this.bufferSize = 5});

  /// تنعيم الاتجاه عبر المتوسط الدائري المتحرك
  double smooth(double rawHeading) {
    _buffer.add(rawHeading);
    if (_buffer.length > bufferSize) {
      _buffer.removeAt(0);
    }

    double sinSum = 0, cosSum = 0;
    for (final h in _buffer) {
      sinSum += math.sin(h * math.pi / 180);
      cosSum += math.cos(h * math.pi / 180);
    }
    final avgRad = math.atan2(sinSum / _buffer.length, cosSum / _buffer.length);
    double avgDeg = avgRad * 180 / math.pi;
    if (avgDeg < 0) avgDeg += 360;
    return avgDeg;
  }

  void reset() => _buffer.clear();
}

// ═══════════════════════════════════════════════
// بيانات خطوة المناورة (Turn Maneuver)
// ═══════════════════════════════════════════════

class TurnManeuver {
  final LatLng position;
  final String maneuver; // turn-left, turn-right, uturn-left, straight, etc.
  final String instruction;

  const TurnManeuver({
    required this.position,
    required this.maneuver,
    required this.instruction,
  });
}
