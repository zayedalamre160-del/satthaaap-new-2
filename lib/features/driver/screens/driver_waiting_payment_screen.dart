import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../trip/trip_controller.dart';
import '../../../core/enums/enums.dart';
import 'driver_tracking_screen.dart';

class DriverWaitingPaymentScreen extends ConsumerStatefulWidget {
  final String tripId;

  const DriverWaitingPaymentScreen({super.key, required this.tripId});

  @override
  ConsumerState<DriverWaitingPaymentScreen> createState() =>
      _DriverWaitingPaymentScreenState();
}

class _DriverWaitingPaymentScreenState
    extends ConsumerState<DriverWaitingPaymentScreen> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    // بدء الاستماع للرحلة لضمان تلقي تحديثات الحالة (مثل دفع العميل)
    Future.microtask(() {
      ref.read(tripControllerProvider.notifier).startTripStream(widget.tripId);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Listen to trip state
    ref.listen(tripControllerProvider, (previous, next) {
      final trip = next.activeTrip;
      if (trip != null && !_isNavigating) {
        final status = TripStatus.fromString(trip['status']);
        // If customer paid, proceed to tracking screen (navigation map)
        if (status.index >= TripStatus.paid.index &&
            status != TripStatus.completed) {
          _isNavigating = true;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => DriverTripTrackingScreen(tripId: widget.tripId),
            ),
          );
        } else if (status == TripStatus.cancelledByCustomer ||
            status == TripStatus.cancelledByDriver) {
          _isNavigating = true;
          Navigator.of(context).pop();
        }
      } else if (trip == null && !_isNavigating) {
        _isNavigating = true;
        Navigator.of(context).pop();
      }
    });

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        appBar: AppBar(
          title: const Text(
            'انتظار الدفع',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: AppTheme.cardBg,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon showing waiting state
                Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppTheme.warningAmber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.warningAmber.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Icon(
                        Icons.hourglass_empty,
                        size: 60,
                        color: AppTheme.warningAmber,
                      ),
                    )
                    .animate(onPlay: (controller) => controller.repeat())
                    .shimmer(duration: 2.seconds, color: Colors.white54),
                const SizedBox(height: 32),

                // Text and loader
                const Text(
                  'في انتظار دفع العميل',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(duration: 500.ms),
                const SizedBox(height: 12),

                Text(
                  'الرجاء الانتظار ريثما يقوم العميل بإتمام عملية الدفع للبدء...',
                  style: TextStyle(fontSize: 16, color: AppTheme.textMuted),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 300.ms, duration: 500.ms),
                const SizedBox(height: 40),

                const CircularProgressIndicator(
                  color: AppTheme.primaryBlue,
                  strokeWidth: 3,
                ),
                const SizedBox(height: 60),

                // Cancel button for driver
                OutlinedButton.icon(
                  onPressed: () => _cancelTrip(context),
                  icon: const Icon(Icons.cancel, color: AppTheme.errorRed),
                  label: const Text(
                    'إلغاء الرحلة',
                    style: TextStyle(color: AppTheme.errorRed, fontSize: 16),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    side: const BorderSide(color: AppTheme.errorRed),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _cancelTrip(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        title: const Text(
          'إلغاء الرحلة',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'هل أنت متأكد من إلغاء الرحلة؟',
          style: TextStyle(color: AppTheme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('تراجع', style: TextStyle(color: AppTheme.primaryBlue)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ref
                  .read(tripControllerProvider.notifier)
                  .cancelTripByDriver(widget.tripId);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم إلغاء الرحلة'),
                  backgroundColor: AppTheme.errorRed,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
