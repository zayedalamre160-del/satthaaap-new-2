import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import 'package:intl/intl.dart';

final adminAllTicketsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final client = Supabase.instance.client;
      final response = await client
          .from('support_tickets')
          .select('*, user:user_id(*)')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    });

class AdminTicketsScreen extends ConsumerWidget {
  const AdminTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(adminAllTicketsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('إدارة تذاكر الدعم الفني'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(adminAllTicketsProvider),
          ),
        ],
      ),
      body: ticketsAsync.when(
        data: (tickets) {
          if (tickets.isEmpty) {
            return const Center(
              child: Text('لا توجد تذاكر دعم فني محالة إليك.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              return _AdminTicketCard(ticket: ticket);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('حدث خطأ: $err')),
      ),
    );
  }
}

class _AdminTicketCard extends ConsumerWidget {
  final Map<String, dynamic> ticket;

  const _AdminTicketCard({required this.ticket});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Color statusColor;
    String statusText;
    switch (ticket['status']) {
      case 'open':
        statusColor = Colors.orange;
        statusText = 'مفتوحة (تحتاج رد)';
        break;
      case 'in_progress':
        statusColor = Colors.blue;
        statusText = 'قيد المراجعة';
        break;
      case 'resolved':
      case 'closed':
        statusColor = Colors.green;
        statusText = 'مغلقة';
        break;
      default:
        statusColor = Colors.grey;
        statusText = 'مجهولة';
    }

    final createdAt = DateTime.tryParse(ticket['created_at'] ?? '');
    final dateStr = createdAt != null
        ? DateFormat('yyyy/MM/dd hh:mm a').format(createdAt)
        : '';
    final user = ticket['user'];

    return Card(
      elevation: 2,
      color: AppTheme.cardBg,
      shape: RoundedRectangleBorder(borderRadius: AppTheme.radiusLarge),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    ticket['issue_type'] ?? 'شكوى',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(),
            if (user != null)
              Text(
                'صاحب التذكرة: ${user['full_name']} (${user['role'] == 'driver' ? 'سائق' : 'عميل'})',
              ),
            if (user != null && user['phone'] != null)
              Text('الجوال: ${user['phone']}'),
            const SizedBox(height: 8),
            const Text(
              'الوصف المكتوب:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              ticket['description'] ?? 'لا يوجد وصف',
              style: const TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            if (ticket['trip_id'] != null)
              Text(
                'رقم الرحلة المرتبطة: ${ticket['trip_id'].toString().substring(0, 8)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateStr,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
                if (ticket['status'] == 'open')
                  ElevatedButton(
                    onPressed: () async {
                      await Supabase.instance.client
                          .from('support_tickets')
                          .update({
                            'status': 'closed',
                            'admin_response': 'تم الحل بواسطه الإدارة',
                          })
                          .eq('id', ticket['id']);
                      ref.invalidate(adminAllTicketsProvider);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('إغلاق وتحديد كمنتهية'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
