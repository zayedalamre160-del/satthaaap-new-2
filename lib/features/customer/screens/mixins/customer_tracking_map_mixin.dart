import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/utils/map_utils.dart';
import '../../../../core/utils/navigation_utils.dart';
import '../../../../core/services/route_service.dart';
import '../../../trip/trip_controller.dart';

/// Mixin يحتوي على كل منطق الخريطة لشاشة تتبع العميل
/// مع تنعيم حركة مؤشر السائق وحرية تحريك الخريطة
mixin CustomerTrackingMapMixin<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {

  // ═══════ Map Controller ═══════
  GoogleMapController? mapController;
  final Set<Marker> markers = {};
  BitmapDescriptor? towTruckIcon;

  // ═══════ Route & ETA ═══════
  final RouteService routeService = RouteService();
  final Set<Polyline> polylines = {};
  String? etaText;
  String? distanceText;
  bool lastPhaseIsPickup = true;
  Timer? routeRefreshTimer;

  // ═══════ Turn Maneuver Icons ═══════
  final Map<String, BitmapDescriptor> _turnIcons = {};
  List<TurnManeuver> currentManeuvers = [];

  // ═══════ Smooth Interpolation ═══════
  LatLng? _displayedDriverPos;
  double _displayedHeading = 0;
  LatLng? _prevDriverPos;
  double _prevHeading = 0;
  LatLng? _targetDriverPos;
  double _targetHeading = 0;
  Timer? _interpolationTimer;

  // ═══════ User Interaction ═══════
  bool _isUserInteracting = false;
  bool _isProgrammaticMove = false;
  Timer? _autoRecenterTimer;
  bool _initialCameraSet = false;

  // ═══════════════════════════════════════════════
  // التهيئة والتنظيف
  // ═══════════════════════════════════════════════

  void initCustomerMapResources() {
    _createTowTruckMarker();
    _preloadTurnIcons();
    routeRefreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      refreshRouteIfNeeded();
    });
  }

  void disposeCustomerMapResources() {
    routeRefreshTimer?.cancel();
    _interpolationTimer?.cancel();
    _autoRecenterTimer?.cancel();
  }

  /// تحميل أيقونات الانعطاف مسبقاً
  Future<void> _preloadTurnIcons() async {
    for (final maneuver in ['turn-right', 'turn-left', 'uturn-right', 'uturn-left']) {
      final icon = await NavigationUtils.createTurnIcon(maneuver);
      if (icon != null) {
        _turnIcons[maneuver] = icon;
      }
    }
  }

  // ═══════════════════════════════════════════════
  // أيقونة السطحة
  // ═══════════════════════════════════════════════

  Future<void> _createTowTruckMarker() async {
    try {
      final icon = await BitmapDescriptor.asset(
        const ImageConfiguration(size: Size(48, 48)),
        'assets/images/tow_truck.png',
      );
      if (mounted) {
        setState(() {
          towTruckIcon = icon;
        });
      }
    } catch (e) {
      debugPrint('⚠️ Error loading custom marker: $e');
    }
  }

  // ═══════════════════════════════════════════════
  // تنعيم حركة مؤشر السائق (Smooth Interpolation)
  // ═══════════════════════════════════════════════

  void _startInterpolation(LatLng newPos, double newHeading) {
    _prevDriverPos = _displayedDriverPos ?? newPos;
    _prevHeading = _displayedHeading;
    _targetDriverPos = newPos;
    _targetHeading = newHeading;

    _interpolationTimer?.cancel();
    const totalFrames = 30; // 30 إطار خلال 1.5 ثانية
    int frame = 0;

    _interpolationTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      frame++;
      final t = frame / totalFrames;
      // منحنى easeInOutCubic
      final easedT = t < 0.5
          ? 4 * t * t * t
          : 1 - ((-2 * t + 2) * (-2 * t + 2) * (-2 * t + 2)) / 2;

      if (_prevDriverPos != null && _targetDriverPos != null) {
        _displayedDriverPos = LatLng(
          _prevDriverPos!.latitude +
              (_targetDriverPos!.latitude - _prevDriverPos!.latitude) * easedT,
          _prevDriverPos!.longitude +
              (_targetDriverPos!.longitude - _prevDriverPos!.longitude) * easedT,
        );

        // تنعيم الاتجاه (مع معالجة 0/360)
        double diff = _targetHeading - _prevHeading;
        if (diff > 180) diff -= 360;
        if (diff < -180) diff += 360;
        _displayedHeading = _prevHeading + diff * easedT;

        if (frame % 5 == 0 && mounted) {
          setState(() {});
        }
        
        // تحريك الكاميرا ببطء لتتبع السائق إذا لم يكن المستخدم يتفاعل
        if (!_isUserInteracting && mapController != null) {
          mapController!.moveCamera(
             CameraUpdate.newLatLng(_displayedDriverPos!)
          );
        }
      }

      if (frame >= totalFrames) {
        timer.cancel();
        _displayedDriverPos = _targetDriverPos;
        _displayedHeading = _targetHeading;
        if (mounted) setState(() {});
      }
    });
  }

  // ═══════════════════════════════════════════════
  // تحديث المسار
  // ═══════════════════════════════════════════════

  void refreshRouteIfNeeded() {
    final tripState = ref.read(tripControllerProvider);
    final trip = tripState.activeTrip;
    if (trip == null) return;
    final status = tripState.tripStatus ?? TripStatus.pending;
    final driverLat = (trip['driver_current_lat'] as num?)?.toDouble();
    final driverLng = (trip['driver_current_lng'] as num?)?.toDouble();
    if (driverLat != null && driverLng != null) {
      fetchRouteAndETA(trip, status, LatLng(driverLat, driverLng));
    }
  }

  // ═══════════════════════════════════════════════
  // جلب المسار ووقت الوصول
  // ═══════════════════════════════════════════════

  Future<void> fetchRouteAndETA(
    Map<String, dynamic> trip,
    TripStatus status,
    LatLng driverPos,
  ) async {
    LatLng? destination;
    bool isToPickup = false;

    if (status.index >= TripStatus.paid.index &&
        status.index < TripStatus.liftedConfirmed.index) {
      final pLat = (trip['pickup_lat'] as num?)?.toDouble();
      final pLng = (trip['pickup_lng'] as num?)?.toDouble();
      if (pLat != null && pLng != null) {
        destination = LatLng(pLat, pLng);
        isToPickup = true;
      }
    } else if (status.index >= TripStatus.liftedConfirmed.index &&
        status.index < TripStatus.completed.index) {
      final dLat = (trip['dropoff_lat'] as num?)?.toDouble();
      final dLng = (trip['dropoff_lng'] as num?)?.toDouble();
      if (dLat != null && dLng != null) {
        destination = LatLng(dLat, dLng);
        isToPickup = false;
      }
    }

    if (destination == null) {
      if (mounted) {
        setState(() {
          polylines.clear();
          etaText = null;
          distanceText = null;
          currentManeuvers = [];
        });
      }
      return;
    }

    if (isToPickup != lastPhaseIsPickup) {
      lastPhaseIsPickup = isToPickup;
      routeService.resetOrigin();
      polylines.clear();
      etaText = null;
      distanceText = null;
      currentManeuvers = [];
    }

    final routeData = await routeService.fetchRoute(
      origin: driverPos,
      destination: destination,
    );

    if (routeData != null && mounted) {
      setState(() {
        polylines.clear();

        // خط المسار مع ظل وحدود
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route_shadow'),
            points: routeData.polylinePoints,
            color: Colors.black.withValues(alpha: 0.15),
            width: 10,
          ),
        );
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route_border'),
            points: routeData.polylinePoints,
            color: isToPickup
                ? const Color(0xFF1557B0)
                : const Color(0xFF0D652D),
            width: 8,
          ),
        );
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: routeData.polylinePoints,
            color: isToPickup
                ? const Color(0xFF4285F4)
                : const Color(0xFF34A853),
            width: 5,
          ),
        );

        etaText = routeData.duration;
        distanceText = routeData.distance;
        currentManeuvers = routeData.maneuvers;
      });
    }
  }

  // ═══════════════════════════════════════════════
  // بناء الخريطة
  // ═══════════════════════════════════════════════

  Widget buildCustomerLiveMap(Map<String, dynamic> trip, TripStatus status, BuildContext context) {
    final pickupLat = (trip['pickup_lat'] as num?)?.toDouble();
    final pickupLng = (trip['pickup_lng'] as num?)?.toDouble();
    final dropoffLat = (trip['dropoff_lat'] as num?)?.toDouble();
    final dropoffLng = (trip['dropoff_lng'] as num?)?.toDouble();
    final rawDriverLat = (trip['driver_current_lat'] as num?)?.toDouble();
    final rawDriverLng = (trip['driver_current_lng'] as num?)?.toDouble();
    final rawDriverHeading = (trip['driver_heading'] as num?)?.toDouble() ?? 0.0;

    // تنعيم حركة مؤشر السائق
    if (rawDriverLat != null && rawDriverLng != null) {
      final rawPos = LatLng(rawDriverLat, rawDriverLng);
      if (_targetDriverPos == null ||
          (rawPos.latitude - _targetDriverPos!.latitude).abs() > 0.00001 ||
          (rawPos.longitude - _targetDriverPos!.longitude).abs() > 0.00001) {
        _startInterpolation(rawPos, rawDriverHeading);
      }
    }

    final driverLat = _displayedDriverPos?.latitude ?? rawDriverLat;
    final driverLng = _displayedDriverPos?.longitude ?? rawDriverLng;
    final driverHeading = _displayedDriverPos != null
        ? _displayedHeading
        : rawDriverHeading;

    markers.clear();

    // Pickup marker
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

    // Dropoff marker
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

    // مؤشرات الانعطاف
    for (int i = 0; i < currentManeuvers.length; i++) {
      final maneuver = currentManeuvers[i];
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

    LatLng targetCamera;
    double initialZoom = 14;
    if (pickupLat != null && pickupLng != null) {
      targetCamera = LatLng(pickupLat, pickupLng);
      initialZoom = 15;
    } else {
      targetCamera = const LatLng(24.4539, 54.3773);
    }
    if (driverLat != null &&
        driverLng != null &&
        status.index >= TripStatus.paid.index) {
      final driverPos = LatLng(driverLat, driverLng);
      targetCamera = driverPos;
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: driverPos,
          rotation: driverHeading,
          icon: towTruckIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          anchor: const Offset(0.5, 0.5),
          zIndexInt: 2,
        ),
      );

      // ملاحظة: fetchRouteAndETA يُستدعى فقط من Timer كل 15 ثانية
      // لمنع تسريب طلبات API

      // تحريك الكاميرا الأولي فقط
      if (!_initialCameraSet && !_isUserInteracting) {
        _initialCameraSet = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mapController != null) {
            _isProgrammaticMove = true;
            MapUtils.animateToDriverLocation(
              mapController!,
              driverLocation: driverPos,
              bearing: driverHeading,
            );
          }
        });
      }
    } else if (pickupLat != null && pickupLng != null && dropoffLat != null && dropoffLng != null) {
      if (!_initialCameraSet) {
        _initialCameraSet = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mapController != null) {
            final swLat = pickupLat < dropoffLat ? pickupLat : dropoffLat;
            final swLng = pickupLng < dropoffLng ? pickupLng : dropoffLng;
            final neLat = pickupLat > dropoffLat ? pickupLat : dropoffLat;
            final neLng = pickupLng > dropoffLng ? pickupLng : dropoffLng;
            _isProgrammaticMove = true;
            MapUtils.animateToBounds(
              mapController!,
              southwest: LatLng(swLat, swLng),
              northeast: LatLng(neLat, neLng),
              padding: 100,
            );
          }
        });
      }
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
          initialCameraPosition: CameraPosition(target: targetCamera, zoom: initialZoom),
          style: MapUtils.getMapStyle(context),
          onMapCreated: (controller) {
            mapController = controller;
          },
          onCameraMoveStarted: () {
            if (_isProgrammaticMove) {
              _isProgrammaticMove = false;
              return;
            }
            // المستخدم يحرك الخريطة يدوياً
            if (!_isUserInteracting) {
              setState(() => _isUserInteracting = true);
              _autoRecenterTimer?.cancel();
              _autoRecenterTimer = Timer(const Duration(seconds: 8), () {
                if (mounted) {
                  setState(() => _isUserInteracting = false);
                  if (mapController != null && _displayedDriverPos != null) {
                     _isProgrammaticMove = true;
                     mapController!.animateCamera(CameraUpdate.newLatLngZoom(_displayedDriverPos!, 16));
                  }
                }
              });
            }
          },
          markers: Set<Marker>.of(markers),
          polylines: Set<Polyline>.of(polylines),
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          padding: EdgeInsets.only(bottom: showETA ? 120 : 0),
        ),
        if (showETA) _buildGoogleMapsCustomerUI(
            status, 
            (driverLat != null && driverLng != null) ? LatLng(driverLat, driverLng) : targetCamera
        ),
        // زر إعادة التوسيط
        if (_isUserInteracting && driverLat != null && driverLng != null)
          Positioned(
            bottom: MediaQuery.of(context).size.height * 0.5,
            right: 16,
            child: GestureDetector(
              onTap: () {
                _autoRecenterTimer?.cancel();
                setState(() => _isUserInteracting = false);
                if (mapController != null) {
                  _isProgrammaticMove = true;
                  MapUtils.animateToDriverLocation(
                    mapController!,
                    driverLocation: LatLng(driverLat, driverLng),
                    bearing: _displayedHeading,
                  );
                }
              },
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF4285F4),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.my_location,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGoogleMapsCustomerUI(TripStatus status, LatLng driverPos) {
    if (etaText == null) return const SizedBox.shrink();

    final isToPickup = status.index < TripStatus.liftedConfirmed.index;
    final label = isToPickup ? 'وصول السطحة' : 'وصول المركبة';
    final color = isToPickup ? AppTheme.primaryBlue : Colors.green;

    return Positioned(
      bottom: 12,
      left: 12,
      right: 12,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 15,
              offset: Offset(0, 5),
            ),
          ],
          border: Border.all(color: color.withValues(alpha: 0.2), width: 2),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isToPickup ? Icons.local_shipping : Icons.flag,
                color: color,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14, 
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted
                    ),
                  ),
                  const SizedBox(height: 4),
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
                      const SizedBox(width: 6),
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
                ],
              ),
            ),
            if (distanceText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  distanceText!,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
