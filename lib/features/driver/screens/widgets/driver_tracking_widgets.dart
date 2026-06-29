import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/enums/trip_status.dart';

class DriverTrackingNavChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const DriverTrackingNavChip({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 6,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DriverTrackingPaymentTimer extends StatelessWidget {
  final int remainingSeconds;

  const DriverTrackingPaymentTimer({super.key, required this.remainingSeconds});

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: remainingSeconds < 60 ? Colors.red : Colors.orange,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.hourglass_empty, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(
              'انتظار الدفع ${_formatTime(remainingSeconds)}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DriverTrackingBottomPanel extends StatelessWidget {
  final TripStatus status;
  final double price;
  final Color statusColor;
  final bool isUpdating;
  final Function(TripStatus, {String? confirmMessage}) onUpdateStatus;

  const DriverTrackingBottomPanel({
    super.key,
    required this.status,
    required this.price,
    required this.statusColor,
    required this.isUpdating,
    required this.onUpdateStatus,
  });

  Widget _buildActionButton(BuildContext context, TripStatus currentStatus) {
    if (isUpdating) {
      return const Center(child: CircularProgressIndicator());
    }

    switch (currentStatus) {
      case TripStatus.accepted:
        // في انتظار دفع العميل - لا يوجد زر
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.warningAmber.withValues(alpha: 0.1),
            borderRadius: AppTheme.radiusMedium,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.hourglass_empty, color: Colors.orange, size: 24),
              SizedBox(width: 12),
              Text(
                'في انتظار دفع العميل',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
        );

      case TripStatus.paid:
        return _actionButton(
          'في الطريق للعميل',
          Icons.directions_car,
          Colors.blue,
          () => onUpdateStatus(TripStatus.enRoutePickup),
        );

      case TripStatus.enRoutePickup:
        return _actionButton(
          'وصلت موقع استلام المركبة',
          Icons.location_on,
          Colors.orange,
          () => onUpdateStatus(TripStatus.arrivedPickup),
        );

      case TripStatus.arrivedPickup:
        return _actionButton(
          'تم رفع السطحة',
          Icons.local_shipping,
          Colors.purple,
          () => onUpdateStatus(
            TripStatus.lifted,
            confirmMessage:
                'بالموافقة على هذا الإجراء، أنت تتحمل المسؤولية الكاملة عن السيارة.\n\nالتطبيق غير مسؤول عن أي أضرار.',
          ),
        );

      case TripStatus.lifted:
        // السائق ينتظر تأكيد العميل
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.warningAmber.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.warningAmber.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              const Icon(Icons.hourglass_top, size: 48, color: Colors.orange),
              const SizedBox(height: 12),
              const Text(
                'انتظر موافقة العميل',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'يجب على العميل تأكيد رفع السيارة قبل المتابعة',
                style: TextStyle(fontSize: 14, color: AppTheme.textMuted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );

      case TripStatus.liftedConfirmed:
        // العميل أكد - يمكن للسائق المتابعة
        return _actionButton(
          'في الطريق لتسليم المركبة',
          Icons.route,
          Colors.teal,
          () => onUpdateStatus(TripStatus.enRouteDropoff),
        );

      case TripStatus.enRouteDropoff:
        return _actionButton(
          'وصلت موقع تسليم المركبة',
          Icons.flag,
          Colors.green,
          () => onUpdateStatus(TripStatus.arrivedDropoff),
        );

      case TripStatus.arrivedDropoff:
        return _actionButton(
          'تم إنزال المركبة',
          Icons.check,
          Colors.teal,
          () => onUpdateStatus(TripStatus.vehicleDropped),
        );

      case TripStatus.vehicleDropped:
        return _actionButton(
          'إنهاء الرحلة',
          Icons.check_circle,
          Colors.green[800]!,
          () => onUpdateStatus(TripStatus.completed),
        );

      case TripStatus.completed:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.successGreen.withValues(alpha: 0.15),
            borderRadius: AppTheme.radiusMedium,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 32),
              SizedBox(width: 12),
              Text(
                'تم إنهاء الرحلة بنجاح',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
          ),
        );

      default:
        return const SizedBox();
    }
  }

  Widget _actionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontSize: 18)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    status.arabicName,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              Text(
                '${price.toStringAsFixed(0)} درهم',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildActionButton(context, status),
        ],
      ),
    );
  }
}
