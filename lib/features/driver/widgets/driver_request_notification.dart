import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants.dart';
import '../../../core/constants/service_types.dart';
import '../../../core/theme/app_theme.dart';
import '../../trip/trip_controller.dart';
import '../../auth/auth_controller.dart';

/// Provider for incoming trip requests for driver
final driverRequestsProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  final repo = ref.watch(tripRepositoryProvider);

  // Try to get userId from profile first, fallback to Supabase auth
  final profileUserId = ref.watch(authControllerProvider).profile?['id'];
  final supabaseUserId = Supabase.instance.client.auth.currentUser?.id;
  final userId = profileUserId ?? supabaseUserId;

  debugPrint(
    '🔔 DriverRequestsProvider: profileUserId=$profileUserId, supabaseUserId=$supabaseUserId, using=$userId',
  );

  if (userId == null) {
    debugPrint('❌ DriverRequestsProvider: No user ID available!');
    return Stream.value([]);
  }

  // Use a stream controller to combine realtime and polling
  final controller = StreamController<List<Map<String, dynamic>>>();

  // Start the realtime stream
  final subscription = repo
      .streamDriverRequests(userId)
      .listen(
        (data) {
          debugPrint(
            '🔔 DriverRequestsProvider: Stream received ${data.length} pending requests',
          );
          controller.add(data);
        },
        onError: (error) {
          debugPrint('❌ DriverRequestsProvider: Stream error: $error');
        },
      );

  // Also do an initial fetch to ensure we have the latest data
  repo
      .getDriverPendingRequests(userId)
      .then((data) {
        debugPrint(
          '🔔 DriverRequestsProvider: Initial fetch found ${data.length} pending requests',
        );
        controller.add(data);
      })
      .catchError((e) {
        debugPrint('❌ DriverRequestsProvider: Initial fetch error: $e');
      });

  // Cleanup when provider is disposed
  ref.onDispose(() {
    subscription.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Driver Request Notification Widget - Shows incoming ride requests
class DriverRequestNotification extends ConsumerStatefulWidget {
  final Map<String, dynamic> request;
  final void Function(String tripId)? onAccepted;
  final VoidCallback onDismiss;

  const DriverRequestNotification({
    super.key,
    required this.request,
    this.onAccepted,
    required this.onDismiss,
  });

  @override
  ConsumerState<DriverRequestNotification> createState() =>
      _DriverRequestNotificationState();
}

class _DriverRequestNotificationState
    extends ConsumerState<DriverRequestNotification> {
  late Timer _timer;
  int _remainingSeconds = 60;
  bool _isProcessing = false;
  String _pickupAddress = 'جاري التحديد...';
  String _dropoffAddress = 'جاري التحديد...';
  double? _distanceKm;

  @override
  void initState() {
    super.initState();
    _calculateRemainingTime();
    _startTimer();
    _loadLocationDetails();
  }

  void _calculateRemainingTime() {
    _remainingSeconds = 60;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
        widget.onDismiss();
      }
    });
  }

  /// Load address names and calculate distance
  Future<void> _loadLocationDetails() async {
    final pickupLat = widget.request['pickup_lat'] as num?;
    final pickupLng = widget.request['pickup_lng'] as num?;
    final dropoffLat = widget.request['dropoff_lat'] as num?;
    final dropoffLng = widget.request['dropoff_lng'] as num?;

    // Geocode pickup and dropoff locations in parallel
    if (pickupLat != null && pickupLng != null) {
      _geocodeLocation(pickupLat.toDouble(), pickupLng.toDouble()).then((name) {
        if (mounted) setState(() => _pickupAddress = name);
      });
    }

    if (dropoffLat != null && dropoffLng != null) {
      _geocodeLocation(dropoffLat.toDouble(), dropoffLng.toDouble()).then((
        name,
      ) {
        if (mounted) setState(() => _dropoffAddress = name);
      });
    }

    // Calculate distance from driver to pickup
    if (pickupLat != null && pickupLng != null) {
      _calculateDistanceToPickup(pickupLat.toDouble(), pickupLng.toDouble());
    }
  }

  /// Get address name from coordinates using Google Geocoding API
  Future<String> _geocodeLocation(double lat, double lng) async {
    try {
      final apiKey = AppConstants.googleMapsApiKey;
      if (apiKey.isEmpty) return 'موقع ($lat, $lng)';

      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json?latlng=$lat,$lng&key=$apiKey&language=ar',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK' && (data['results'] as List).isNotEmpty) {
          // Try to get a short, meaningful address
          final results = data['results'] as List;

          // Look for a neighborhood or route level address
          for (final result in results) {
            final types = (result['types'] as List?) ?? [];
            if (types.contains('neighborhood') ||
                types.contains('sublocality') ||
                types.contains('route')) {
              return result['formatted_address'] ?? '';
            }
          }

          // Fallback to first result but try to shorten it
          final fullAddress = results[0]['formatted_address'] as String? ?? '';
          // Take first 2-3 parts of address
          final parts = fullAddress.split(' - ');
          if (parts.length > 2) {
            return '${parts[0]} - ${parts[1]}';
          }
          final commaParts = fullAddress.split('،');
          if (commaParts.length > 2) {
            return '${commaParts[0]}،${commaParts[1]}';
          }
          return fullAddress.length > 60
              ? '${fullAddress.substring(0, 57)}...'
              : fullAddress;
        }
      }
      return 'موقع محدد';
    } catch (e) {
      debugPrint('Geocode error: $e');
      return 'موقع محدد';
    }
  }

  /// Calculate distance from driver's current location to pickup point
  Future<void> _calculateDistanceToPickup(
    double pickupLat,
    double pickupLng,
  ) async {
    try {
      final driverProfile = ref.read(authControllerProvider).profile;
      double? driverLat = driverProfile?['lat'] as double?;
      double? driverLng = driverProfile?['lng'] as double?;

      // If no stored location, try to get current location
      if (driverLat == null || driverLng == null) {
        try {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 3),
            ),
          );
          driverLat = position.latitude;
          driverLng = position.longitude;
        } catch (e) {
          debugPrint('Could not get current position: $e');
          return;
        }
      }

      final distance = Geolocator.distanceBetween(
        driverLat,
        driverLng,
        pickupLat,
        pickupLng,
      );

      if (mounted) {
        setState(() {
          _distanceKm = distance / 1000;
        });
      }
    } catch (e) {
      debugPrint('Distance calculation error: $e');
    }
  }

  Future<void> _acceptRequest() async {
    setState(() => _isProcessing = true);
    try {
      final tripId = widget.request['id'] as String;
      final onAccepted = widget.onAccepted;
      final onDismiss = widget.onDismiss;

      await ref.read(tripControllerProvider.notifier).acceptTrip(tripId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم قبول الطلب! في انتظار دفع العميل'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }

      onAccepted?.call(tripId);
      onDismiss();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _rejectRequest() async {
    setState(() => _isProcessing = true);
    await ref
        .read(tripControllerProvider.notifier)
        .rejectTrip(widget.request['id']);
    widget.onDismiss();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final carType = widget.request['car_type'] as String? ?? 'غير محدد';
    final imagePath = ServiceTypes.getImageAsset(carType);
    final price = widget.request['price'];

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with timer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_active, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'طلب جديد!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _remainingSeconds < 15
                        ? AppTheme.errorRed
                        : AppTheme.darkBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$_remainingSeconds ث',
                    style: TextStyle(
                      color: _remainingSeconds < 15
                          ? Colors.white
                          : AppTheme.primaryBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Request details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Vehicle Type with Image & Price Row
                Row(
                  children: [
                    // Vehicle Image
                    Container(
                      width: 80,
                      height: 80,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.darkBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: imagePath != null
                          ? Image.asset(imagePath, fit: BoxFit.contain)
                          : Icon(
                              ServiceTypes.getIcon(carType),
                              size: 48,
                              color: AppTheme.primaryBlue,
                            ),
                    ),
                    const SizedBox(width: 14),

                    // Vehicle Type & Distance
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            carType,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (_distanceKm != null)
                            Row(
                              children: [
                                Icon(
                                  Icons.near_me,
                                  size: 14,
                                  color: AppTheme.primaryBlue,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _distanceKm! < 1
                                      ? '${(_distanceKm! * 1000).toStringAsFixed(0)} م منك'
                                      : '${_distanceKm!.toStringAsFixed(1)} كم منك',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.primaryBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              'جاري حساب المسافة...',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Price
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.successGreen.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${price?.toStringAsFixed(0) ?? '0'}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.successGreen,
                            ),
                          ),
                          const Text(
                            'درهم',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.successGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Locations
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.darkBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      // Pickup
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.trip_origin,
                              color: Colors.green,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'من',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  _pickupAddress,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Dotted line between locations
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 15,
                          top: 4,
                          bottom: 4,
                        ),
                        child: Row(
                          children: [
                            Column(
                              children: List.generate(
                                3,
                                (_) => Container(
                                  width: 2,
                                  height: 4,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 1,
                                  ),
                                  color: AppTheme.textMuted.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Dropoff
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'إلى',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  _dropoffAddress,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isProcessing ? null : _rejectRequest,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: AppTheme.errorRed),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'رفض',
                          style: TextStyle(
                            color: AppTheme.errorRed,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isProcessing ? null : _acceptRequest,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: AppTheme.successGreen,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isProcessing
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'قبول',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
