import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/enums.dart';
import '../../trip/trip_controller.dart';
import 'widgets/driver_tracking_widgets.dart';
import 'mixins/driver_tracking_map_mixin.dart';
import 'mixins/driver_tracking_actions_mixin.dart';

/// شاشة تتبع الرحلة للسائق - عرض تسلسل الأحداث وأزرار التحديث
class DriverTripTrackingScreen extends ConsumerStatefulWidget {
  final String tripId;

  const DriverTripTrackingScreen({super.key, required this.tripId});

  @override
  ConsumerState<DriverTripTrackingScreen> createState() =>
      DriverTripTrackingScreenState();
}

class DriverTripTrackingScreenState
    extends ConsumerState<DriverTripTrackingScreen>
    with
        TickerProviderStateMixin,
        DriverTrackingMapMixin,
        DriverTrackingActionsMixin {
  @override
  void initState() {
    super.initState();
    initMapResources();
    // بدء متابعة الرحلة
    Future.microtask(() {
      ref.read(tripControllerProvider.notifier).startTripStream(widget.tripId);
    });
    // تحديث المسار كل 15 ثانية
    startRouteRefreshTimer(() {
      _refreshRouteIfNeeded();
    });
  }

  @override
  void dispose() {
    disposeMapResources();
    disposeActionResources();
    super.dispose();
  }

  void _refreshRouteIfNeeded() {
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

  @override
  Widget build(BuildContext context) {
    final tripState = ref.watch(tripControllerProvider);
    final trip = tripState.activeTrip;

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تتبع الرحلة')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final status = tripState.tripStatus ?? TripStatus.pending;
    final pickupLat = (trip['pickup_lat'] as num?)?.toDouble();
    final pickupLng = (trip['pickup_lng'] as num?)?.toDouble();
    final dropoffLat = (trip['dropoff_lat'] as num?)?.toDouble();
    final dropoffLng = (trip['dropoff_lng'] as num?)?.toDouble();
    final price = (trip['price'] as num?)?.toDouble() ?? 0;
    final showNavigationControls = hasNavigationPhase(status);
    final canNavigateToPickup = canManualNavigateToPickup(status);
    final canNavigateToDropoff = canManualNavigateToDropoff(status);

    // بدء أو إيقاف تحديث الموقع الحي
    if (status.index >= TripStatus.accepted.index &&
        status != TripStatus.completed &&
        status != TripStatus.cancelledByCustomer &&
        status != TripStatus.cancelledByDriver &&
        status != TripStatus.paymentTimeout &&
        status != TripStatus.rejected) {
      startLocationTracking(ref, widget.tripId);
    } else {
      stopLocationTracking();
    }

    // بدء مؤقت الدفع
    handlePaymentTimer(status, trip, ref, widget.tripId);

    return PopScope(
      canPop: true,
      child: Scaffold(
        body: Stack(
          children: [
            // الخريطة تأخذ كل الشاشة
            buildLiveMap(trip, status, context),
            // زر رجوع صغير شفاف
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 12,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.black87,
                    size: 20,
                  ),
                ),
              ),
            ),
            // أزرار الوجهة - chips صغيرة أنيقة
            if (showNavigationControls)
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 60,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (canNavigateToPickup)
                      DriverTrackingNavChip(
                        icon: Icons.trip_origin,
                        label: 'الاستلام',
                        color: const Color(0xFF34A853),
                        onTap: pickupLat != null && pickupLng != null
                            ? () => confirmChangeDestination(
                                pickupLat,
                                pickupLng,
                                'موقع الاستلام',
                                onConfirmed: () => setManualNavigationTarget(
                                  pickupLat,
                                  pickupLng,
                                  'موقع الاستلام',
                                ),
                              )
                            : null,
                      ),
                    if (canNavigateToPickup && canNavigateToDropoff)
                      const SizedBox(width: 8),
                    if (canNavigateToDropoff)
                      DriverTrackingNavChip(
                        icon: Icons.flag,
                        label: 'التسليم',
                        color: const Color(0xFFEA4335),
                        onTap: dropoffLat != null && dropoffLng != null
                            ? () => confirmChangeDestination(
                                dropoffLat,
                                dropoffLng,
                                'موقع التسليم',
                                onConfirmed: () => setManualNavigationTarget(
                                  dropoffLat,
                                  dropoffLng,
                                  'موقع التسليم',
                                ),
                              )
                            : null,
                      ),
                  ],
                ),
              ),
            // زر إعادة التوسيط
            if (showNavigationControls)
              Positioned(
                bottom: 200,
                right: 16,
                child: GestureDetector(
                  onTap: () => recenterCamera(ref),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isUserInteracting
                          ? const Color(0xFF4285F4)
                          : Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      isUserInteracting ? Icons.navigation : Icons.my_location,
                      color: isUserInteracting
                          ? Colors.white
                          : const Color(0xFF4285F4),
                      size: 22,
                    ),
                  ),
                ),
              ),
            // زر فتح الملاحة الخارجية الحقيقية
            if (showNavigationControls)
              Positioned(
                bottom: 255,
                right: 16,
                child: GestureDetector(
                  onTap: () => openExternalNavigation(context, trip, status),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A73E8),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.navigation, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'ملاحة حقيقية',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // زر إلغاء الرحلة
            if (status.index < TripStatus.liftedConfirmed.index)
              Positioned(
                bottom: 200,
                left: 16,
                child: GestureDetector(
                  onTap: isUpdating
                      ? null
                      : () => cancelTrip(ref, widget.tripId),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.errorRed,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            // انتظار الدفع - يظهر فقط في حالة الانتظار
            if (status == TripStatus.accepted)
              Positioned(
                bottom: 115,
                left: 0,
                right: 0,
                child: DriverTrackingPaymentTimer(
                  remainingSeconds: paymentRemainingSeconds,
                ),
              ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: DriverTrackingBottomPanel(
                status: status,
                price: price,
                statusColor: getStatusColor(status),
                isUpdating: isUpdating,
                onUpdateStatus: (newStatus, {String? confirmMessage}) =>
                    updateStatus(
                      ref,
                      newStatus,
                      confirmMessage: confirmMessage,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
