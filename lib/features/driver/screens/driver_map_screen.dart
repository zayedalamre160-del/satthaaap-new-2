import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/extensions.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/location_service.dart';
import '../../../features/auth/auth_controller.dart';

/// Driver Map Screen with Online/Offline toggle
class DriverMapScreen extends ConsumerStatefulWidget {
  const DriverMapScreen({super.key});

  @override
  ConsumerState<DriverMapScreen> createState() => _DriverMapScreenState();
}

class _DriverMapScreenState extends ConsumerState<DriverMapScreen> {
  final LocationService _locationService = LocationService();
  GoogleMapController? _mapController;
  bool _isOnline = false;
  bool _isLoading = true;
  LatLng? _currentLocation;
  StreamSubscription<Position>? _positionStream;

  @override
  void initState() {
    super.initState();
    _loadInitialState();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  void _startLocationStream() {
    _positionStream?.cancel();
    _positionStream = _locationService.getPositionStream().listen((pos) {
      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
      });
      // Update location dynamically if driver is online
      if (_isOnline) {
        ref
            .read(authControllerProvider.notifier)
            .updateLocation(pos.latitude, pos.longitude);
      }
    });
  }

  void _stopLocationStream() {
    _positionStream?.cancel();
    _positionStream = null;
  }

  Future<void> _loadInitialState() async {
    // Load current online status from profile
    final authState = ref.read(authControllerProvider);
    if (authState.profile != null) {
      setState(() {
        _isOnline = authState.profile!['is_online'] == true;
      });
    }

    // Get current location
    final pos = await _locationService.getCurrentLocation();
    if (pos != null && mounted) {
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
        _isLoading = false;
      });
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: _currentLocation!, zoom: 15),
        ),
      );
      if (_isOnline) {
        ref
            .read(authControllerProvider.notifier)
            .updateLocation(pos.latitude, pos.longitude);
        _startLocationStream(); // Start listening if already online
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _toggleOnline(bool value) async {
    setState(() => _isOnline = value);
    await ref.read(authControllerProvider.notifier).setOnlineStatus(value);

    // Provide initial lat/lng and start tracking if turning online, else stop tracking
    if (value) {
      if (_currentLocation != null) {
        ref
            .read(authControllerProvider.notifier)
            .updateLocation(
              _currentLocation!.latitude,
              _currentLocation!.longitude,
            );
      }
      _startLocationStream();
    } else {
      _stopLocationStream();
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value ? 'أنت الآن متصل ويمكن للعملاء رؤيتك' : 'أنت الآن غير متصل',
          ),
          backgroundColor: value ? Colors.green : Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('خريطة السائق'),
        actions: [
          Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _isOnline
                  ? AppTheme.successGreen.withValues(alpha: 0.15)
                  : AppTheme.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isOnline
                    ? AppTheme.successGreen.withValues(alpha: 0.3)
                    : AppTheme.cardBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _isOnline
                        ? AppTheme.successGreen
                        : AppTheme.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _isOnline ? context.tr('متصل', 'Online') : 'غير متصل',
                  style: TextStyle(
                    color: _isOnline
                        ? AppTheme.successGreen
                        : AppTheme.textMuted,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Switch(
                  value: _isOnline,
                  onChanged: _toggleOnline,
                  activeTrackColor: AppTheme.successGreen.withValues(
                    alpha: 0.4,
                  ),
                  thumbColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppTheme.successGreen;
                    }
                    return AppTheme.textMuted;
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target:
                  _currentLocation ??
                  const LatLng(
                    AppConstants.defaultLat,
                    AppConstants.defaultLng,
                  ),
              zoom: 14,
            ),
            onMapCreated: (controller) => _mapController = controller,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
          ),

          // Loading indicator
          if (_isLoading) const Center(child: CircularProgressIndicator()),

          // Status Card at bottom
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _isOnline
                              ? AppTheme.successGreen.withValues(alpha: 0.15)
                              : AppTheme.darkBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isOnline ? Icons.wifi : Icons.wifi_off,
                          color: _isOnline
                              ? AppTheme.successGreen
                              : AppTheme.textMuted,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isOnline ? 'أنت متصل الآن' : context.tr('أنت غير متصل', 'You are offline'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              _isOnline
                                  ? 'يمكن للعملاء رؤيتك وإرسال طلبات لك'
                                  : 'فعّل الاتصال لاستقبال الطلبات',
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!_isOnline) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _toggleOnline(true),
                        icon: const Icon(Icons.power_settings_new),
                        label: const Text('ابدأ العمل'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // My Location Button
          Positioned(
            bottom: 200,
            right: 16,
            child: FloatingActionButton.small(
              heroTag: 'driver_location',
              backgroundColor: AppTheme.cardBg,
              onPressed: _loadInitialState,
              child: Icon(Icons.my_location, color: AppTheme.primaryBlue),
            ),
          ),
        ],
      ),
    );
  }
}
