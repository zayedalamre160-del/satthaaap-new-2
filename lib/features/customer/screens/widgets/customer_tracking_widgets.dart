import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/enums/trip_status.dart';

class CustomerTrackingDriverInfoCard extends StatelessWidget {
  final String driverName;
  final double price;
  final TripStatus status;
  final Color statusColor;

  const CustomerTrackingDriverInfoCard({
    super.key,
    required this.driverName,
    required this.price,
    required this.status,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryBlue,
            AppTheme.primaryBlue.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: AppTheme.radiusMedium,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.white,
            child: Text(
              driverName.isNotEmpty ? driverName[0].toUpperCase() : '؟',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryBlue,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driverName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${price.toStringAsFixed(0)} درهم',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              status.arabicName,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CustomerTrackingStatusCard extends StatelessWidget {
  final TripStatus status;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const CustomerTrackingStatusCard({
    super.key,
    required this.status,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, size: 48, color: color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CustomerTrackingTimeline extends StatelessWidget {
  final TripStatus status;

  const CustomerTrackingTimeline({super.key, required this.status});

  Widget _buildItem(
    String title,
    bool isCompleted,
    IconData icon, {
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isCompleted ? AppTheme.successGreen : AppTheme.cardBorder,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCompleted ? Icons.check : icon,
              color: Colors.white,
              size: 14,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isCompleted ? FontWeight.w600 : FontWeight.normal,
                color: isCompleted ? AppTheme.textPrimary : AppTheme.textMuted,
              ),
            ),
          ),
          if (!isLast)
            Container(
              width: 2,
              height: 20,
              color: isCompleted ? AppTheme.successGreen : AppTheme.cardBorder,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: AppTheme.radiusMedium,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'تسلسل الرحلة',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildItem(
            'تم الدفع',
            status.index >= TripStatus.paid.index,
            Icons.payment,
          ),
          _buildItem(
            'السائق في الطريق',
            status.index >= TripStatus.enRoutePickup.index,
            Icons.directions_car,
          ),
          _buildItem(
            'وصل السائق',
            status.index >= TripStatus.arrivedPickup.index,
            Icons.location_on,
          ),
          _buildItem(
            'تم رفع السيارة',
            status.index >= TripStatus.lifted.index,
            Icons.local_shipping,
          ),
          _buildItem(
            'تأكيدك على الرفع',
            status.index >= TripStatus.liftedConfirmed.index,
            Icons.verified_user,
          ),
          _buildItem(
            'في الطريق للتوصيل',
            status.index >= TripStatus.enRouteDropoff.index,
            Icons.route,
          ),
          _buildItem(
            'وصل للتوصيل',
            status.index >= TripStatus.arrivedDropoff.index,
            Icons.flag,
          ),
          _buildItem(
            'تم إنزال السيارة',
            status.index >= TripStatus.vehicleDropped.index,
            Icons.car_rental,
          ),
          _buildItem(
            'تمت الرحلة',
            status == TripStatus.completed,
            Icons.check_circle,
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class CustomerTrackingCompletedCard extends StatelessWidget {
  final VoidCallback onHomePressed;

  const CustomerTrackingCompletedCard({super.key, required this.onHomePressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.successGreen.withValues(alpha: 0.15),
        borderRadius: AppTheme.radiusMedium,
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 48),
          const SizedBox(height: 12),
          const Text(
            'تمت الرحلة بنجاح!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.successGreen,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'شكراً لاستخدامك ديسكافري',
            style: TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onHomePressed,
            child: const Text('العودة للرئيسية'),
          ),
        ],
      ),
    );
  }
}
