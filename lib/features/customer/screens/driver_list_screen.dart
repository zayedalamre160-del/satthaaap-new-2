import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/services/pricing_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../trip/trip_controller.dart';
import 'waiting_approval_screen.dart';

/// Stream provider for online drivers (real-time updates)
final onlineDriversStreamProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>((ref, carType) {
      final repo = ref.watch(tripRepositoryProvider);
      return repo.streamOnlineDrivers(carType: carType);
    });

/// Driver List Screen - Shows nearby available drivers
class DriverListScreen extends ConsumerStatefulWidget {
  final LatLng pickup;
  final LatLng dropoff;
  final String carType;
  final String? customerVehiclePlate;
  final String? customerVehicleModel;

  const DriverListScreen({
    super.key,
    required this.pickup,
    required this.dropoff,
    required this.carType,
    this.customerVehiclePlate,
    this.customerVehicleModel,
  });

  @override
  ConsumerState<DriverListScreen> createState() => _DriverListScreenState();
}

class _DriverListScreenState extends ConsumerState<DriverListScreen> {
  late double _estimatedPrice;
  final Set<Marker> _markers = {};
  BitmapDescriptor? _towTruckIcon;
  String _sortBy = 'nearest'; // nearest, rating
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _createTowTruckMarker();
    _estimatedPrice = PricingService.calculatePrice(
      pickup: widget.pickup,
      dropoff: widget.dropoff,
      carType: widget.carType,
    );

    Future.microtask(() {
      ref
          .read(tripControllerProvider.notifier)
          .searchDrivers(carType: widget.carType);
    });
  }

  /// Calculate distance from pickup to driver in km
  double _getDriverDistance(Map<String, dynamic> driver) {
    final lat = (driver['lat'] as num?)?.toDouble();
    final lng = (driver['lng'] as num?)?.toDouble();
    if (lat == null || lng == null) return 0;
    return Geolocator.distanceBetween(
          widget.pickup.latitude,
          widget.pickup.longitude,
          lat,
          lng,
        ) /
        1000;
  }

  /// Estimate ETA in minutes (rough: 40 km/h average)
  int _getDriverETA(Map<String, dynamic> driver) {
    final distKm = _getDriverDistance(driver);
    return (distKm / 40 * 60).ceil().clamp(1, 999);
  }

  /// Sort drivers by selected criteria
  List<Map<String, dynamic>> _sortDrivers(List<Map<String, dynamic>> drivers) {
    final sorted = List<Map<String, dynamic>>.from(drivers);
    if (_sortBy == 'rating') {
      sorted.sort((a, b) {
        final ra = (a['average_rating'] as num?)?.toDouble() ?? 0;
        final rb = (b['average_rating'] as num?)?.toDouble() ?? 0;
        return rb.compareTo(ra);
      });
    } else {
      // nearest
      sorted.sort((a, b) {
        return _getDriverDistance(a).compareTo(_getDriverDistance(b));
      });
    }
    return sorted;
  }

  void _selectDriver(Map<String, dynamic> driver) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _DriverDetailsSheet(
        parentContext: context,
        driver: driver,
        pickup: widget.pickup,
        dropoff: widget.dropoff,
        carType: widget.carType,
        price: _estimatedPrice,
        distanceKm: _getDriverDistance(driver),
        etaMinutes: _getDriverETA(driver),
        customerVehiclePlate: widget.customerVehiclePlate,
        customerVehicleModel: widget.customerVehicleModel,
      ),
    );
  }

  Future<void> _createTowTruckMarker() async {
    try {
      final ByteData data = await rootBundle.load(
        'assets/images/tow_truck.png',
      );
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 50,
      );
      final ui.FrameInfo fi = await codec.getNextFrame();
      final ByteData? byteData = await fi.image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData != null && mounted) {
        setState(() {
          _towTruckIcon = BitmapDescriptor.bytes(byteData.buffer.asUint8List());
        });
      }
    } catch (e) {
      debugPrint('⚠️ Error loading custom marker: $e');
    }
  }

  void _updateMapMarkers(List<Map<String, dynamic>> drivers) {
    _markers.clear();
    // Add pickup marker
    _markers.add(
      Marker(
        markerId: const MarkerId('pickup'),
        position: widget.pickup,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'موقع الاستلام'),
      ),
    );
    // Add driver markers
    for (var driver in drivers) {
      final lat = (driver['lat'] as num?)?.toDouble();
      final lng = (driver['lng'] as num?)?.toDouble();
      if (lat != null && lng != null) {
        _markers.add(
          Marker(
            markerId: MarkerId(driver['id']),
            position: LatLng(lat, lng),
            icon:
                _towTruckIcon ??
                BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueAzure,
                ),
            infoWindow: InfoWindow(
              title: driver['full_name'] ?? AppStrings.towTruck,
              snippet:
                  '${PricingService.formatPrice(_estimatedPrice)} - انقر للتفاصيل',
              onTap: () => _selectDriver(driver),
            ),
            onTap: () => _selectDriver(driver),
          ),
        );
      }
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Icon(
              Icons.local_shipping_outlined,
              size: 40,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.noDriversAvailable,
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => ref
                .read(tripControllerProvider.notifier)
                .searchDrivers(carType: widget.carType),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text(AppStrings.refresh),
          ),
        ],
      ),
    );
  }

  Widget _buildMapWithDriverSheet(List<Map<String, dynamic>> drivers) {
    _updateMapMarkers(drivers);
    final sorted = _sortDrivers(drivers);

    return Stack(
      children: [
        // Full screen map
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: widget.pickup,
            zoom: 12,
          ),
          onMapCreated: (controller) => _mapController = controller,
          markers: _markers,
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          padding: const EdgeInsets.only(bottom: 200),
        ),

        // My location FAB
        Positioned(
          right: 16,
          top: 16,
          child: FloatingActionButton.small(
            heroTag: 'my_loc_drivers',
            backgroundColor: AppTheme.cardBg,
            onPressed: () {
              _mapController?.animateCamera(
                CameraUpdate.newLatLng(widget.pickup),
              );
            },
            child: Icon(Icons.my_location, color: AppTheme.primaryBlue),
          ),
        ),

        // Driver count badge
        Positioned(
          left: 16,
          top: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardBg.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_shipping,
                  size: 16,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(width: 6),
                Text(
                  '${drivers.length} سائق متاح',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Draggable driver list
        DraggableScrollableSheet(
          initialChildSize: 0.35,
          minChildSize: 0.15,
          maxChildSize: 0.85,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: AppTheme.darkBg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Handle bar
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.textMuted,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Title + filter
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'السائقين القريبين',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Row(
                          children: [
                            _buildSmallChip(
                              'الأقرب',
                              _sortBy == 'nearest',
                              () => setState(() => _sortBy = 'nearest'),
                            ),
                            const SizedBox(width: 6),
                            _buildSmallChip(
                              'تقييم',
                              _sortBy == 'rating',
                              () => setState(() => _sortBy = 'rating'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Driver list
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: sorted.length,
                      itemBuilder: (context, index) {
                        final driver = sorted[index];
                        return _DriverCard(
                          driver: driver,
                          price: _estimatedPrice,
                          distanceKm: _getDriverDistance(driver),
                          etaMinutes: _getDriverETA(driver),
                          onTap: () => _selectDriver(driver),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSmallChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryBlue.withValues(alpha: 0.2)
              : AppTheme.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.textMuted,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripState = ref.watch(tripControllerProvider);
    final driversStream = ref.watch(
      onlineDriversStreamProvider(widget.carType),
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('السائقين القريبين'),
        backgroundColor: AppTheme.cardBg.withValues(alpha: 0.85),
        elevation: 0,
      ),
      body: driversStream.when(
        data: (drivers) => drivers.isEmpty
            ? _buildEmptyState()
            : _buildMapWithDriverSheet(drivers),
        loading: () => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppTheme.primaryBlue),
              const SizedBox(height: 16),
              Text(
                'جاري البحث عن سائقين...',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        error: (error, stack) {
          debugPrint('❌ Driver Stream Error: $error');
          if (tripState.nearbyDrivers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.errorFetchingDrivers,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => ref
                        .read(tripControllerProvider.notifier)
                        .searchDrivers(carType: widget.carType),
                    icon: const Icon(Icons.refresh),
                    label: const Text(AppStrings.retry),
                  ),
                ],
              ),
            );
          }
          return _buildMapWithDriverSheet(tripState.nearbyDrivers);
        },
      ),
    );
  }
}

/// Driver Card Widget - Dark Luxury Design
class _DriverCard extends StatelessWidget {
  final Map<String, dynamic> driver;
  final double price;
  final double distanceKm;
  final int etaMinutes;
  final VoidCallback onTap;

  const _DriverCard({
    required this.driver,
    required this.price,
    required this.distanceKm,
    required this.etaMinutes,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rating = (driver['average_rating'] as num?)?.toDouble();
    final name = driver['full_name'] ?? AppStrings.towTruck;
    final vehicleType = driver['vehicle_type'] ?? AppStrings.towTruck;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.cardDecoration,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTheme.radiusMedium,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              // Top row: Avatar + Name + Price
              Row(
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.primaryBlue.withValues(
                      alpha: 0.2,
                    ),
                    child: Text(
                      name[0].toUpperCase(),
                      style: TextStyle(
                        color: AppTheme.primaryBlue,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name + Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (rating != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.successGreen.withValues(
                                    alpha: 0.2,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.star,
                                      size: 12,
                                      color: AppTheme.successGreen,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      rating.toStringAsFixed(1),
                                      style: TextStyle(
                                        color: AppTheme.successGreen,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Icon(
                              Icons.local_shipping,
                              size: 13,
                              color: AppTheme.primaryBlue,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              vehicleType,
                              style: TextStyle(
                                color: AppTheme.primaryBlue,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Price
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        PricingService.formatPrice(price),
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        AppStrings.estimatedPrice,
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ETA + Distance row
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.darkBg,
                        borderRadius: AppTheme.radiusSmall,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.access_time_filled,
                            size: 14,
                            color: AppTheme.primaryBlue,
                          ),
                          const SizedBox(width: 6),
                          Column(
                            children: [
                              const Text(
                                'ETA',
                                style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 9,
                                ),
                              ),
                              Text(
                                '$etaMinutes دقيقة',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.darkBg,
                        borderRadius: AppTheme.radiusSmall,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.navigation,
                            size: 14,
                            color: AppTheme.primaryBlue,
                          ),
                          const SizedBox(width: 6),
                          Column(
                            children: [
                              const Text(
                                'المسافة',
                                style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 9,
                                ),
                              ),
                              Text(
                                '${distanceKm.toStringAsFixed(1)} كم',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Request Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text(
                    'طلب السائق',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Driver Details Bottom Sheet - Dark Design
class _DriverDetailsSheet extends ConsumerWidget {
  final BuildContext parentContext;
  final Map<String, dynamic> driver;
  final LatLng pickup;
  final LatLng dropoff;
  final String carType;
  final double price;
  final double distanceKm;
  final int etaMinutes;
  final String? customerVehiclePlate;
  final String? customerVehicleModel;

  const _DriverDetailsSheet({
    required this.parentContext,
    required this.driver,
    required this.pickup,
    required this.dropoff,
    required this.carType,
    required this.price,
    required this.distanceKm,
    required this.etaMinutes,
    this.customerVehiclePlate,
    this.customerVehicleModel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripState = ref.watch(tripControllerProvider);
    final name = driver['full_name'] ?? AppStrings.driver;
    final rating = (driver['average_rating'] as num?)?.toDouble();
    final vehicleType = driver['vehicle_type'] ?? AppStrings.towTruck;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: AppTheme.primaryBlue.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Driver Avatar
          CircleAvatar(
            radius: 40,
            backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.2),
            child: Text(
              name[0].toUpperCase(),
              style: TextStyle(
                color: AppTheme.primaryBlue,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Driver Name
          Text(
            name,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),

          // Vehicle + Rating
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_shipping, color: AppTheme.textMuted, size: 16),
              const SizedBox(width: 4),
              Text(
                vehicleType,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(width: 16),
              Icon(Icons.star, color: Colors.amber, size: 16),
              const SizedBox(width: 4),
              Text(
                rating?.toStringAsFixed(1) ?? '5.0',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Stats Row
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.darkBg,
                    borderRadius: AppTheme.radiusSmall,
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$etaMinutes',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'دقيقة وصول',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.darkBg,
                    borderRadius: AppTheme.radiusSmall,
                  ),
                  child: Column(
                    children: [
                      Text(
                        distanceKm.toStringAsFixed(1),
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'كم',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Price Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.totalPrice,
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                Text(
                  PricingService.formatPrice(price),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Request Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: tripState.isLoading
                  ? null
                  : () async {
                      await ref
                          .read(tripControllerProvider.notifier)
                          .requestRide(
                            pickup: pickup,
                            dropoff: dropoff,
                            driverId: driver['id'],
                            carType: carType,
                            price: price,
                            customerVehiclePlate: customerVehiclePlate,
                            customerVehicleModel: customerVehicleModel,
                          );
                      if (context.mounted) {
                        final tripId =
                            ref
                                .read(tripControllerProvider)
                                .activeTrip?['id'] ??
                            '';
                        Navigator.pop(context);

                        if (parentContext.mounted) {
                          Navigator.push(
                            parentContext,
                            MaterialPageRoute(
                              builder: (_) => WaitingApprovalScreen(
                                tripId: tripId,
                                driverName: name,
                              ),
                            ),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: tripState.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppStrings.requestDriver,
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
