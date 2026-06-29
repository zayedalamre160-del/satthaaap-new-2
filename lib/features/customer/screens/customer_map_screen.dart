import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/places_service.dart';
import '../../../core/providers/app_settings_provider.dart';
import 'vehicle_details_screen.dart';

/// Customer Map Screen - Location Selection
class CustomerMapScreen extends ConsumerStatefulWidget {
  const CustomerMapScreen({super.key});

  @override
  ConsumerState<CustomerMapScreen> createState() => _CustomerMapScreenState();
}

class _CustomerMapScreenState extends ConsumerState<CustomerMapScreen> {
  final LocationService _locationService = LocationService();
  GoogleMapController? _mapController;

  // Selected Locations
  LatLng? _pickupLocation;
  LatLng? _dropoffLocation;

  // UI State
  bool _isSelectingPickup = true; // true = pickup, false = dropoff
  final Set<Marker> _markers = {};

  // Search State
  final PlacesService _placesService = PlacesService();
  final TextEditingController _searchController = TextEditingController();
  List<PlacePrediction> _predictions = [];
  String? _sessionToken;
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();
  Timer? _debounceTimer;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    _sessionToken ??= DateTime.now().millisecondsSinceEpoch.toString();

    if (_searchController.text.trim().isEmpty) {
      _removeOverlay();
      setState(() {
        _predictions = [];
        _isSearching = false;
      });
      return;
    }

    // Debounce: wait 400ms after user stops typing
    _debounceTimer?.cancel();
    setState(() => _isSearching = true);
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _placesService
          .getAutocomplete(
            input: _searchController.text,
            sessionToken: _sessionToken,
          )
          .then((predictions) {
            if (mounted) {
              setState(() {
                _predictions = predictions;
                _isSearching = false;
              });
              if (predictions.isNotEmpty) {
                _showOverlay();
              } else if (_searchController.text.isNotEmpty) {
                _showOverlay(); // Show "no results" state
              }
            }
          });
    });
  }

  void _showOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: MediaQuery.of(context).size.width - 32,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 56),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            color: AppTheme.cardBg,
            shadowColor: Colors.black54,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _predictions.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off,
                            color: AppTheme.textMuted,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'لا توجد نتائج',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shrinkWrap: true,
                        itemCount: _predictions.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.08),
                          indent: 56,
                        ),
                        itemBuilder: (context, index) {
                          final prediction = _predictions[index];
                          return ListTile(
                            dense: true,
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.location_on_rounded,
                                color: AppTheme.primaryBlue,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              prediction.mainText ??
                                  prediction.description ??
                                  '',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: prediction.secondaryText != null
                                ? Text(
                                    prediction.secondaryText!,
                                    style: TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            onTap: () => _selectPlace(prediction),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  Future<void> _selectPlace(PlacePrediction prediction) async {
    _removeOverlay();
    _searchController.clear();
    FocusScope.of(context).unfocus();

    if (prediction.placeId != null) {
      final details = await _placesService.getPlaceDetails(
        prediction.placeId!,
        sessionToken: _sessionToken,
      );

      if (details != null && details.lat != null && details.lng != null) {
        final position = LatLng(details.lat!, details.lng!);
        _sessionToken = null; // Reset session token

        final isArabic = ref.read(appSettingsProvider).isArabic;
        setState(() {
          if (_isSelectingPickup) {
            _pickupLocation = position;
          } else {
            _dropoffLocation = position;
          }
          _updateMarkers(isArabic);
        });

        _mapController?.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: position, zoom: 15),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _removeOverlay();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    final pos = await _locationService.getCurrentLocation();
    final isArabic = ref.read(appSettingsProvider).isArabic;
    if (pos != null && mounted) {
      setState(() {
        _pickupLocation = LatLng(pos.latitude, pos.longitude);
        _updateMarkers(isArabic);
      });
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: _pickupLocation!, zoom: 15),
        ),
      );
    }
  }

  void _updateMarkers(bool isArabic) {
    _markers.clear();

    if (_pickupLocation != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('pickup'),
          position: _pickupLocation!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: InfoWindow(
            title: isArabic ? 'موقع استلام المركبة' : 'Pickup Location',
          ),
        ),
      );
    }

    if (_dropoffLocation != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('dropoff'),
          position: _dropoffLocation!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: isArabic ? 'موقع تسليم المركبة' : 'Dropoff Location',
          ),
        ),
      );
    }
  }

  void _onMapTapped(LatLng position) {
    final isArabic = ref.read(appSettingsProvider).isArabic;
    setState(() {
      if (_isSelectingPickup) {
        _pickupLocation = position;
      } else {
        _dropoffLocation = position;
      }
      _updateMarkers(isArabic);
    });
  }

  bool get _canProceed => _pickupLocation != null && _dropoffLocation != null;

  void _proceedToVehicleDetails() {
    final isArabic = ref.read(appSettingsProvider).isArabic;
    if (!_canProceed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'الرجاء تحديد موقعي الاستلام والتسليم'
                : 'Please select pickup and dropoff locations',
          ),
        ),
      );
      return;
    }

    // Navigate to Vehicle Details Screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VehicleDetailsScreen(
          pickup: _pickupLocation!,
          dropoff: _dropoffLocation!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(appSettingsProvider).isArabic;

    return Scaffold(
      body: Stack(
        children: [
          // Map
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(AppConstants.defaultLat, AppConstants.defaultLng),
              zoom: 12,
            ),
            onMapCreated: (controller) => _mapController = controller,
            onTap: _onMapTapped,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            markers: _markers,
          ),

          // Center Pin (for drag selection)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: Icon(
                Icons.location_on,
                size: 48,
                color: _isSelectingPickup ? Colors.green : Colors.red,
              ),
            ),
          ),

          // Top Search Bar
          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: CompositedTransformTarget(
              link: _layerLink,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: _isSelectingPickup
                        ? (isArabic
                              ? 'ابحث عن مكان (مول، مطعم، حي، شارع...)'
                              : 'Search for a place...')
                        : (isArabic
                              ? 'ابحث عن موقع التسليم...'
                              : 'Search for dropoff location...'),
                    hintStyle: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    prefixIcon: _isSearching
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          )
                        : Icon(Icons.search, color: AppTheme.primaryBlue),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: AppTheme.textMuted),
                            onPressed: () {
                              _searchController.clear();
                              _removeOverlay();
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),

          // My Location Button
          Positioned(
            bottom: 220,
            right: 16,
            child: FloatingActionButton.small(
              heroTag: 'my_location',
              backgroundColor: AppTheme.cardBg,
              onPressed: _getCurrentLocation,
              child: Icon(Icons.my_location, color: AppTheme.primaryBlue),
            ),
          ),

          // Bottom Panel - Simplified
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Location Selector Tabs
                    Row(
                      children: [
                        Expanded(
                          child: _LocationTab(
                            label: isArabic
                                ? 'موقع الاستلام'
                                : 'Pickup Location',
                            icon: Icons.trip_origin,
                            isSelected: _isSelectingPickup,
                            isSet: _pickupLocation != null,
                            color: Colors.green,
                            onTap: () =>
                                setState(() => _isSelectingPickup = true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _LocationTab(
                            label: isArabic
                                ? 'موقع التسليم'
                                : 'Dropoff Location',
                            icon: Icons.location_on,
                            isSelected: !_isSelectingPickup,
                            isSet: _dropoffLocation != null,
                            color: Colors.red,
                            onTap: () =>
                                setState(() => _isSelectingPickup = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Navigation Hint
                    if (_pickupLocation == null || _dropoffLocation == null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          _pickupLocation == null
                              ? (isArabic
                                    ? 'حدد موقع الاستلام على الخريطة'
                                    : 'Select Pickup Location on the map')
                              : (isArabic
                                    ? 'حدد موقع التسليم على الخريطة'
                                    : 'Select Dropoff Location on the map'),
                          style: TextStyle(
                            color: _pickupLocation == null
                                ? Colors.green
                                : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    // Proceed Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _canProceed
                            ? _proceedToVehicleDetails
                            : null,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppTheme.primaryBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          isArabic
                              ? 'التالي (اختيار المركبة)'
                              : 'Next (Select Vehicle)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Location Tab Button Widget
class _LocationTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isSet;
  final Color color;
  final VoidCallback onTap;

  const _LocationTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isSet,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : AppTheme.darkBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSet ? color : AppTheme.textMuted, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? color : AppTheme.textMuted,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isSet)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.check_circle, color: Colors.green, size: 16),
              ),
          ],
        ),
      ),
    );
  }
}
