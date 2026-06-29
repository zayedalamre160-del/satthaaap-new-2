import 'dart:io';
import 'package:geolocator/geolocator.dart';

class LocationService {
  Future<Position?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    return await Geolocator.getCurrentPosition();
  }

  Stream<Position> getPositionStream() {
    late LocationSettings locationSettings;
    if (DefaultPlatform.isAndroid) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
        forceLocationManager:
            false, // استخدام FusedLocationProvider لتحديث أسرع
        intervalDuration: const Duration(seconds: 1),
        // Foreground service required for background location works
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationText: "جاري تتبع الرحلة في الخلفية...",
          notificationTitle: "ديسكافري",
          enableWakeLock: true,
        ),
      );
    } else if (DefaultPlatform.isIOS || DefaultPlatform.isMacOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 2,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
      );
    }
    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }
}

class DefaultPlatform {
  static bool get isAndroid =>
      const bool.fromEnvironment('dart.library.io') && Platform.isAndroid;
  static bool get isIOS =>
      const bool.fromEnvironment('dart.library.io') && Platform.isIOS;
  static bool get isMacOS =>
      const bool.fromEnvironment('dart.library.io') && Platform.isMacOS;
}
