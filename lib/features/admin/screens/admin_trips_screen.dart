import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../admin_controller.dart';
import 'package:intl/intl.dart';

class AdminTripsScreen extends ConsumerWidget {
  const AdminTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsAsyncValue = ref.watch(allTripsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('سجل الرحلات الشامل'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(allTripsProvider);
            },
          ),
        ],
      ),
      body: tripsAsyncValue.when(
        data: (trips) {
          if (trips.isEmpty) {
            return const Center(child: Text('لا يوجد رحلات مسجلة.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: trips.length,
            itemBuilder: (context, index) {
              final trip = trips[index];
              final customer = trip['customer'];
              final driver = trip['driver'];
              final status = trip['status'];
              final price = trip['price'];
              final createdAt = DateTime.tryParse(trip['created_at'] ?? '');
              final formattedDate = createdAt != null
                  ? DateFormat('yyyy/MM/dd hh:mm a').format(createdAt)
                  : 'تاريخ غير معروف';

              return Card(
                elevation: 2,
                color: AppTheme.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: AppTheme.radiusLarge,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: _getStatusColor(
                      status,
                    ).withValues(alpha: 0.2),
                    child: Icon(Icons.route, color: _getStatusColor(status)),
                  ),
                  title: Text(
                    'رقم: ${trip['id'].toString().substring(0, 8)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('الحالة: ${_getStatusLabel(status)}'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('التاريخ: $formattedDate'),
                          const SizedBox(height: 8),
                          Text(
                            'العميل: ${customer?['full_name'] ?? 'غير معروف'}',
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'السائق: ${driver?['full_name'] ?? 'لم يتم القبول بعد'}',
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'السعر: ${price != null ? "$price ريال" : "لم يحدد"}',
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'من: ${trip['pickup_address'] ?? 'موقع الالتقاء'}',
                          ),
                          Text(
                            'إلى: ${trip['dropoff_address'] ?? 'وجهة التنزيل'}',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('خطأ: $error', style: const TextStyle(color: Colors.red)),
        ),
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'انتظار';
      case 'accepted':
        return 'مقبولة';
      case 'completed':
        return 'منتهية بنجاح';
      case 'cancelled_by_customer':
        return 'ألغيت من العميل';
      case 'cancelled_by_driver':
        return 'ألغيت من السائق';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'accepted':
      case 'en_route_pickup':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled_by_customer':
      case 'cancelled_by_driver':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
