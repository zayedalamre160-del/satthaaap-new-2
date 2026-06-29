import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/utils/map_utils.dart';
import '../../../../core/utils/navigation_utils.dart';
import '../../../../core/services/route_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../trip/trip_controller.dart';

/// Mixin يحتوي على كل منطق الخريطة، الملاحة، تتبع الموقع، والأنيميشن
mixin DriverTrackingMapMixin<T extends ConsumerStatefulWidget>
    on ConsumerState<T>, TickerProviderStateMixin<T> {
  // ═══════ Map Controller ═══════
  GoogleMapController? mapController;
  final Set<Marker> markers = {};
  final Set<Polyline> polylines = {};

  // ═══════ Location Tracking ═══════
  final LocationService _locationService = LocationService();
  StreamSubscription<Position>? _locationSubscription;
  bool _isLocationTrackingStarted = false;

  // ═══════ Kalman Filter لتنعيم GPS ═══════
  final SimpleKalmanFilter _kalmanLat = SimpleKalmanFilter(
    initialEstimate: 0,
    errorEstimate: 1.0,
    errorMeasure: 3.0,
    q: 0.01,
  );
  final SimpleKalmanFilter _kalmanLng = SimpleKalmanFilter(
    initialEstimate: 0,
    errorEstimate: 1.0,
    errorMeasure: 3.0,
    q: 0.01,
  );
  bool _kalmanInitialized = false;

  // ═══════ Route & ETA ═══════
  final RouteService _routeService = RouteService();
  String? etaText;
  String? distanceText;
  bool lastPhaseIsPickup = true;
  Timer? _routeRefreshTimer;
  LatLng? _manualNavigationDestination;
  String? _manualNavigationLabel;

  // ═══════ Off-Route Detection ═══════
  List<LatLng> _currentRoutePoints = [];
  bool _isOffRoute = false;

  // ═══════ Navigation Arrow ═══════
  BitmapDescriptor? navArrowIcon;

  // ═══════ Turn Maneuver Icons ═══════
  final Map<String, BitmapDescriptor> _turnIcons = {};
  List<TurnManeuver> _currentManeuvers = [];

  // ═══════ User Interaction ═══════
  bool isUserInteracting = false;
  bool _isProgrammaticMove = false;
  Timer? _autoRecenterTimer;

  // ═══════ Smooth Interpolation ═══════
  AnimationController? _animController;
  Animation<double>? _animation;
  LatLng? displayedDriverPos;
  double displayedHeading = 0;
  LatLng? _prevDriverPos;
  double _prevHeading = 0;
  LatLng? _targetDriverPos;
  double _targetHeading = 0;
  bool _animControllerInitialized = false;

  // ═══════ Heading Smoothing ═══════
  final HeadingSmoother _headingSmoother = HeadingSmoother(bufferSize: 5);

  // ═══════ Camera Animation State ═══════
  bool _isCameraFollowing = true;

  // ═══════ Initial camera set ═══════
  bool _initialCameraSet = false;

  // ═══════════════════════════════════════════════
  // التهيئة والتنظيف
  // ═══════════════════════════════════════════════

  void initMapResources() {
    _createNavArrowIcon();
    _preloadTurnIcons();
  }

  void disposeMapResources() {
    _routeRefreshTimer?.cancel();
    _autoRecenterTimer?.cancel();
    _animController?.dispose();
    stopLocationTracking();
  }

  void startRouteRefreshTimer(VoidCallback onRefresh) {
    _routeRefreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      onRefresh();
    });
  }

  // ═══════════════════════════════════════════════
  // إنشاء سهم الملاحة
  // ═══════════════════════════════════════════════

  Future<void> _createNavArrowIcon() async {
    final icon = await NavigationUtils.createNavArrowIcon();
    if (icon != null && mounted) {
      setState(() => navArrowIcon = icon);
    }
  }

  /// تحميل أيقونات الانعطاف مسبقاً
  Future<void> _preloadTurnIcons() async {
    for (final maneuver in [
      'turn-right',
      'turn-left',
      'uturn-right',
      'uturn-left',
    ]) {
      final icon = await NavigationUtils.createTurnIcon(maneuver);
      if (icon != null) {
        _turnIcons[maneuver] = icon;
      }
    }
  }

  // ═══════════════════════════════════════════════
  // تتبع الموقع
  // ═══════════════════════════════════════════════

  void startLocationTracking(WidgetRef ref, String tripId) {
    if (_isLocationTrackingStarted) return;
    _isLocationTrackingStarted = true;

    // إرسال الموقع الحالي فوراً
    _pushCurrentLocation(ref);

    _locationSubscription?.cancel();
    _locationSubscription = _locationService.getPositionStream().listen(
      (Position position) {
        if (mounted) {
          // تطبيق Kalman Filter لتنعيم GPS
          if (!_kalmanInitialized) {
            _kalmanLat.reset(position.latitude);
            _kalmanLng.reset(position.longitude);
            _kalmanInitialized = true;
          }
          final filteredLat = _kalmanLat.filter(position.latitude);
          final filteredLng = _kalmanLng.filter(position.longitude);
          final smoothedHeading = _headingSmoother.smooth(position.heading);
          final filteredPos = LatLng(filteredLat, filteredLng);

          // كشف الخروج عن المسار
          _checkOffRoute(filteredPos);

          _animateDriverPosition(filteredPos, smoothedHeading);
          ref
              .read(tripControllerProvider.notifier)
              .updateDriverLocation(filteredLat, filteredLng, smoothedHeading);
        }
      },
      onError: (e) {
        debugPrint('Error in location stream: $e');
      },
    );
  }

  void stopLocationTracking() {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _isLocationTrackingStarted = false;
  }

  Future<void> _pushCurrentLocation(WidgetRef ref) async {
    try {
      final pos = await _locationService.getCurrentLocation();
      if (pos != null && mounted) {
        await ref
            .read(tripControllerProvider.notifier)
            .updateDriverLocation(pos.latitude, pos.longitude, pos.heading);
      }
    } catch (e) {
      debugPrint('Error pushing location: $e');
    }
  }

  // ═══════════════════════════════════════════════
  // كشف الخروج عن المسار (Off-Route Detection)
  // ═══════════════════════════════════════════════

  void _checkOffRoute(LatLng driverPos) {
    if (_currentRoutePoints.isEmpty) return;

    // حساب أقرب نقطة على المسار
    double minDist = double.infinity;
    for (final point in _currentRoutePoints) {
      final dist = _haversineDistance(driverPos, point);
      if (dist < minDist) minDist = dist;
    }

    // إذا كان السائق أبعد من 80 متر عن أقرب نقطة
    final wasOffRoute = _isOffRoute;
    _isOffRoute = minDist > 80;

    if (_isOffRoute && !wasOffRoute) {
      debugPrint(
        '⚠️ Off-route detected! Distance: ${minDist.toStringAsFixed(0)}m',
      );
      // إعادة حساب المسار فوراً
      _routeService.resetOrigin();
    }
  }

  /// حساب المسافة بين نقطتين بالأمتار (Haversine)
  double _haversineDistance(LatLng a, LatLng b) {
    const earthRadius = 6371000.0;
    final dLat = (b.latitude - a.latitude) * math.pi / 180;
    final dLng = (b.longitude - a.longitude) * math.pi / 180;
    final aLat = a.latitude * math.pi / 180;
    final bLat = b.latitude * math.pi / 180;
    final h =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(aLat) *
            math.cos(bLat) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * earthRadius * math.asin(math.sqrt(h));
  }

  // ═══════════════════════════════════════════════
  // تنعيم حركة السهم (Smooth Position Interpolation)
  // ═══════════════════════════════════════════════

  void _initAnimController() {
    if (_animControllerInitialized) return;
    _animControllerInitialized = true;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _animation = CurvedAnimation(
      parent: _animController!,
      curve: Curves.easeInOutCubic,
    );
    _animController!.addListener(_onAnimationTick);
    _animController!.addStatusListener((animStatus) {
      if (animStatus == AnimationStatus.completed) {
        if (mounted) setState(() {});
      }
    });
  }

  void _animateDriverPosition(LatLng newPos, double newHeading) {
    _prevDriverPos = displayedDriverPos ?? newPos;
    _prevHeading = displayedHeading;
    _targetDriverPos = newPos;
    _targetHeading = newHeading;

    _initAnimController();

    _animController!.reset();

    _animController!.reset();
    _isCameraFollowing = true;
    _animController!.forward();
  }

  void _onAnimationTick() {
    final t = _animation?.value ?? _animController!.value;
    if (_prevDriverPos != null && _targetDriverPos != null) {
      displayedDriverPos = LatLng(
        _prevDriverPos!.latitude +
            (_targetDriverPos!.latitude - _prevDriverPos!.latitude) * t,
        _prevDriverPos!.longitude +
            (_targetDriverPos!.longitude - _prevDriverPos!.longitude) * t,
      );
      // تنعيم الاتجاه (مع معالجة 0/360)
      double diff = _targetHeading - _prevHeading;
      if (diff > 180) diff -= 360;
      if (diff < -180) diff += 360;
      displayedHeading = _prevHeading + diff * t;

      // تحديث الواجهة كل 5 إطارات لتوفير الموارد
      if ((_animController!.value * 100).toInt() % 20 == 0) {
        if (mounted) setState(() {});
      }

      // تحريك الكاميرا بسلاسة فائقة (60fps)
      if (_isCameraFollowing && !isUserInteracting && mapController != null) {
        final offsetTarget = NavigationUtils.offsetLatLng(
          displayedDriverPos!.latitude,
          displayedDriverPos!.longitude,
          displayedHeading,
          180, // مسافة الإزاحة أمام السائق
        );

        mapController!.moveCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: offsetTarget,
              zoom: 18.5,
              tilt: 60, // ميل ملاحة حقيقي 3D
              bearing: displayedHeading,
            ),
          ),
        );
      }
    }
  }

  /// إعادة توسيط الكاميرا
  void recenterCamera(WidgetRef ref) {
    final pos = displayedDriverPos;
    final heading = displayedHeading;

    if (pos == null) {
      final tripState = ref.read(tripControllerProvider);
      final trip = tripState.activeTrip;
      if (trip == null) return;
      final driverLat = (trip['driver_current_lat'] as num?)?.toDouble();
      final driverLng = (trip['driver_current_lng'] as num?)?.toDouble();
      final driverHeading = (trip['driver_heading'] as num?)?.toDouble() ?? 0.0;
      if (driverLat == null || driverLng == null) return;
      _doRecenter(LatLng(driverLat, driverLng), driverHeading);
      return;
    }

    _doRecenter(pos, heading);
  }

  void _doRecenter(LatLng driverPos, double driverHeading) {
    _autoRecenterTimer?.cancel();
    setState(() => isUserInteracting = false);
    _isCameraFollowing = true;
    final offsetTarget = NavigationUtils.offsetLatLng(
      driverPos.latitude,
      driverPos.longitude,
      driverHeading,
      180,
    );
    _isProgrammaticMove = true;
    mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: offsetTarget,
          zoom: 18.5,
          tilt: 60,
          bearing: driverHeading,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // جلب المسار ووقت الوصول
  // ═══════════════════════════════════════════════

  Future<void> fetchRouteAndETA(
    Map<String, dynamic> trip,
    TripStatus status,
    LatLng driverPos,
  ) async {
    final navTarget = resolveNavigationTarget(trip, status);
    final destination = navTarget?.position;
    final isToPickup = navTarget?.isPickup ?? false;

    if (destination == null) {
      if (mounted) {
        setState(() {
          polylines.clear();
          etaText = null;
          distanceText = null;
          _currentManeuvers = [];
        });
      }
      return;
    }

    if (isToPickup != lastPhaseIsPickup) {
      lastPhaseIsPickup = isToPickup;
      _manualNavigationDestination = null;
      _manualNavigationLabel = null;
      _routeService.resetOrigin();
      polylines.clear();
      etaText = null;
      distanceText = null;
      _currentManeuvers = [];
    }

    final routeData = await _routeService.fetchRoute(
      origin: driverPos,
      destination: destination,
    );

    if (routeData != null && mounted) {
      setState(() {
        polylines.clear();

        // خط المسار الرئيسي مع ظل
        // 1. ظل المسار
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route_shadow'),
            points: routeData.polylinePoints,
            color: Colors.black.withValues(alpha: 0.2),
            width: 14,
          ),
        );
        // 2. حدود المسار
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route_border'),
            points: routeData.polylinePoints,
            color: isToPickup
                ? const Color(0xFF1557B0)
                : const Color(0xFF0D652D),
            width: 12,
          ),
        );
        // 3. المسار الرئيسي
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: routeData.polylinePoints,
            color: isToPickup
                ? const Color(0xFF4285F4)
                : const Color(0xFF34A853),
            width: 8,
          ),
        );

        etaText = routeData.duration;
        distanceText = routeData.distance;
        _currentManeuvers = routeData.maneuvers;
        _currentRoutePoints = routeData.polylinePoints;
        _isOffRoute = false;
      });
    }
  }

  // ═══════════════════════════════════════════════
  // بناء الخريطة
  // ═══════════════════════════════════════════════

  Widget buildLiveMap(
    Map<String, dynamic> trip,
    TripStatus status,
    BuildContext context,
  ) {
    final pickupLat = (trip['pickup_lat'] as num?)?.toDouble();
    final pickupLng = (trip['pickup_lng'] as num?)?.toDouble();
    final dropoffLat = (trip['dropoff_lat'] as num?)?.toDouble();
    final dropoffLng = (trip['dropoff_lng'] as num?)?.toDouble();
    final rawLat = (trip['driver_current_lat'] as num?)?.toDouble();
    final rawLng = (trip['driver_current_lng'] as num?)?.toDouble();
    final rawHeading = (trip['driver_heading'] as num?)?.toDouble() ?? 0.0;
    final driverLat = displayedDriverPos?.latitude ?? rawLat;
    final driverLng = displayedDriverPos?.longitude ?? rawLng;
    final driverHeading = displayedDriverPos != null
        ? displayedHeading
        : rawHeading;

    markers.clear();

    // موقع الاستلام
    if (pickupLat != null && pickupLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('pickup'),
          position: LatLng(pickupLat, pickupLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'موقع الاستلام'),
        ),
      );
    }

    // موقع التسليم
    if (dropoffLat != null && dropoffLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('dropoff'),
          position: LatLng(dropoffLat, dropoffLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: 'موقع التسليم'),
        ),
      );
    }

    // مؤشرات الانعطاف على المسار
    for (int i = 0; i < _currentManeuvers.length; i++) {
      final maneuver = _currentManeuvers[i];
      final icon = _turnIcons[maneuver.maneuver];
      if (icon != null) {
        markers.add(
          Marker(
            markerId: MarkerId('turn_$i'),
            position: maneuver.position,
            icon: icon,
            anchor: const Offset(0.5, 0.5),
            flat: true,
            zIndexInt: 5,
            infoWindow: InfoWindow(title: maneuver.instruction),
          ),
        );
      }
    }

    LatLng targetCamera = const LatLng(24.4539, 54.3773);
    double cameraZoom = 14;
    double cameraTilt = 0;
    double cameraBearing = 0;
    bool isNavigating = false;

    if (driverLat != null &&
        driverLng != null &&
        status.index >= TripStatus.accepted.index) {
      final driverPos = LatLng(driverLat, driverLng);
      targetCamera = driverPos;

      isNavigating =
          status.index >= TripStatus.paid.index &&
          status != TripStatus.completed &&
          status != TripStatus.cancelledByCustomer &&
          status != TripStatus.cancelledByDriver;

      if (isNavigating) {
        targetCamera = NavigationUtils.offsetLatLng(
          driverLat,
          driverLng,
          driverHeading,
          180,
        );
        cameraZoom = 18;
        cameraTilt = 55;
        cameraBearing = driverHeading;
      }

      // سهم الملاحة
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: driverPos,
          rotation: driverHeading,
          icon:
              navArrowIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          anchor: const Offset(0.5, 0.5),
          flat: true,
          zIndexInt: 10,
        ),
      );

      // ملاحظة: fetchRouteAndETA يُستدعى فقط من Timer كل 15 ثانية
      // لمنع تسريب طلبات API

      // تحريك الكاميرا الأولي
      if (!_initialCameraSet && isNavigating) {
        _initialCameraSet = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mapController != null && mounted) {
            _isProgrammaticMove = true;
            mapController!.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(
                  target: targetCamera,
                  zoom: 18.5,
                  tilt: 60,
                  bearing: cameraBearing,
                ),
              ),
            );
          }
        });
      }
    } else if (pickupLat != null && pickupLng != null) {
      targetCamera = LatLng(pickupLat, pickupLng);
    }

    final showETA =
        etaText != null &&
        status.index >= TripStatus.paid.index &&
        status.index < TripStatus.completed.index &&
        status != TripStatus.lifted &&
        status != TripStatus.arrivedPickup &&
        status != TripStatus.arrivedDropoff &&
        status != TripStatus.vehicleDropped;

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: targetCamera,
            zoom: cameraZoom,
            tilt: cameraTilt,
            bearing: cameraBearing,
          ),
          style: MapUtils.getMapStyle(context),
          onMapCreated: (controller) {
            mapController = controller;
          },
          onCameraMoveStarted: () {
            if (_isProgrammaticMove) {
              _isProgrammaticMove = false;
              return;
            }
            if (!isUserInteracting && isNavigating) {
              setState(() => isUserInteracting = true);
              _autoRecenterTimer?.cancel();
              _autoRecenterTimer = Timer(const Duration(seconds: 8), () {
                if (mounted) {
                  setState(() => isUserInteracting = false);
                  recenterCamera(ref);
                }
              });
            }
          },
          markers: Set<Marker>.of(markers),
          polylines: Set<Polyline>.of(polylines),
          myLocationEnabled: !isNavigating,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          compassEnabled: false,
          mapToolbarEnabled: false,
          padding: EdgeInsets.only(
            top: showETA ? 140 : 0,
            bottom: isNavigating ? 140 : 0,
          ),
        ),
        if (showETA)
          _buildGoogleMapsNavigationUI(
            status,
            (driverLat != null && driverLng != null)
                ? LatLng(driverLat, driverLng)
                : targetCamera,
          ),
      ],
    );
  }

  Widget _buildGoogleMapsNavigationUI(TripStatus status, LatLng driverPos) {
    final isToPickup = status.index < TripStatus.liftedConfirmed.index;
    final color = isToPickup
        ? const Color(0xFF1557B0)
        : const Color(0xFF0D652D);

    // حساب المسافة للمنعطف القادم
    String nextTurnText = '';
    String nextTurnDistance = '';
    IconData turnIcon = Icons.straight;

    if (_currentManeuvers.isNotEmpty) {
      final maneuver = _currentManeuvers.first;
      nextTurnText = maneuver.instruction;

      final distMeters = _haversineDistance(driverPos, maneuver.position);
      if (distMeters < 50) {
        nextTurnDistance = 'الآن';
        // إزالة المنعطف إذا اقتربنا جداً
        if (distMeters < 15) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _currentManeuvers.isNotEmpty) {
              setState(() {
                _currentManeuvers.removeAt(0);
              });
            }
          });
        }
      } else if (distMeters < 1000) {
        nextTurnDistance = '${distMeters.toStringAsFixed(0)} م';
      } else {
        nextTurnDistance = '${(distMeters / 1000).toStringAsFixed(1)} كم';
      }

      if (maneuver.maneuver.contains('right')) {
        turnIcon = Icons.turn_right;
      } else if (maneuver.maneuver.contains('left')) {
        turnIcon = Icons.turn_left;
      } else if (maneuver.maneuver.contains('uturn')) {
        turnIcon = Icons.u_turn_left;
      }
    } else {
      nextTurnText = 'استمر في المسار';
      turnIcon = Icons.straight;
    }

    return Positioned.fill(
      child: Stack(
        children: [
          // لوحة التوجيه العلوية (Top Banner)
          Positioned(
            top: 50,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black38,
                    blurRadius: 15,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(turnIcon, color: Colors.white, size: 48),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          nextTurnDistance,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                          textDirection: TextDirection.rtl,
                        ),
                        Text(
                          nextTurnText,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // لوحة وقت الوصول السفلية (Bottom ETA Panel)
          Positioned(
            bottom: 12,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
                border: Border.all(
                  color: color.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            etaText?.split(' ').first ?? '--',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: color,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            etaText?.split(' ').skip(1).join(' ') ?? 'دقيقة',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${distanceText ?? '--'} • ${_manualNavigationLabel ?? (isToPickup ? 'نحو الاستلام' : 'نحو الوجهة')}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  // زر إعادة التمركز (يظهر إذا كان المستخدم يحرك الخريطة)
                  if (isUserInteracting)
                    GestureDetector(
                      onTap: () => recenterCamera(ref),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.my_location,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'إعادة تمركز',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool hasNavigationPhase(TripStatus status) {
    return status.index >= TripStatus.paid.index &&
        status.index < TripStatus.completed.index;
  }

  bool canManualNavigateToPickup(TripStatus status) {
    return status.index >= TripStatus.paid.index &&
        status.index < TripStatus.liftedConfirmed.index;
  }

  bool canManualNavigateToDropoff(TripStatus status) {
    return status.index >= TripStatus.liftedConfirmed.index &&
        status.index < TripStatus.completed.index;
  }

  NavigationTarget? resolveNavigationTarget(
    Map<String, dynamic> trip,
    TripStatus status,
  ) {
    if (_manualNavigationDestination != null) {
      final isPickupPhase = canManualNavigateToPickup(status);
      final isDropoffPhase = canManualNavigateToDropoff(status);

      if (isPickupPhase || isDropoffPhase) {
        return NavigationTarget(
          position: _manualNavigationDestination!,
          label: _manualNavigationLabel ?? 'وجهة مخصصة',
          isPickup: isPickupPhase,
        );
      }
    }

    if (status.index >= TripStatus.paid.index &&
        status.index < TripStatus.liftedConfirmed.index) {
      final pLat = (trip['pickup_lat'] as num?)?.toDouble();
      final pLng = (trip['pickup_lng'] as num?)?.toDouble();
      if (pLat != null && pLng != null) {
        return NavigationTarget(
          position: LatLng(pLat, pLng),
          label: 'موقع الاستلام',
          isPickup: true,
        );
      }
    }

    if (status.index >= TripStatus.liftedConfirmed.index &&
        status.index < TripStatus.completed.index) {
      final dLat = (trip['dropoff_lat'] as num?)?.toDouble();
      final dLng = (trip['dropoff_lng'] as num?)?.toDouble();
      if (dLat != null && dLng != null) {
        return NavigationTarget(
          position: LatLng(dLat, dLng),
          label: 'موقع التسليم',
          isPickup: false,
        );
      }
    }

    return null;
  }

  void setManualNavigationTarget(double lat, double lng, String label) {
    _manualNavigationDestination = LatLng(lat, lng);
    _manualNavigationLabel = label;
    _routeService.resetOrigin();
    if (mounted) {
      setState(() {
        polylines.clear();
        etaText = null;
        distanceText = null;
        _currentManeuvers = [];
      });
    }
  }

  Future<void> openExternalNavigation(
    BuildContext context,
    Map<String, dynamic> trip,
    TripStatus status,
  ) async {
    final target = resolveNavigationTarget(trip, status);
    if (target == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا توجد وجهة ملاحة متاحة في هذه المرحلة'),
        ),
      );
      return;
    }

    final lat = target.position.latitude;
    final lng = target.position.longitude;

    final candidateUris = <Uri>[
      if (Platform.isAndroid) Uri.parse('google.navigation:q=$lat,$lng&mode=d'),
      if (Platform.isIOS)
        Uri.parse('comgooglemaps://?daddr=$lat,$lng&directionsmode=driving'),
      if (Platform.isIOS) Uri.parse('maps://?daddr=$lat,$lng&dirflg=d'),
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
      ),
    ];

    for (final uri in candidateUris) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذر فتح تطبيق الملاحة على هذا الجهاز')),
    );
  }
}

class NavigationTarget {
  final LatLng position;
  final String label;
  final bool isPickup;

  const NavigationTarget({
    required this.position,
    required this.label,
    required this.isPickup,
  });
}
