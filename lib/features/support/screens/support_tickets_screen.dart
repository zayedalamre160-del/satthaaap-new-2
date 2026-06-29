import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../support_controller.dart';
import 'create_ticket_screen.dart';

class SupportTicketsScreen extends ConsumerWidget {
  final String userType; // 'customer' or 'driver'

  const SupportTicketsScreen({super.key, required this.userType});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsState = ref.watch(supportControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('مرکز الدعم الفني والشكاوى')),
      body: ticketsState.when(
        data: (tickets) {
          if (tickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.support_agent, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد تذاكر حالياً',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: tickets.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              return _buildTicketCard(ticket);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('حدث خطأ: $err')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CreateTicketScreen(userType: userType),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('تذكرة جديدة'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
    );
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    Color statusColor;
    String statusText;
    switch (ticket['status']) {
      case 'open':
        statusColor = Colors.orange;
        statusText = 'مفتوحة';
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
        ? '${createdAt.year}/${createdAt.month}/${createdAt.day}'
        : '';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ticket['issue_type'] ?? 'شكوى',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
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
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.5),
                    ),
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
            const SizedBox(height: 8),
            Text(
              ticket['description'] ?? '',
              style: TextStyle(color: Colors.grey[700], fontSize: 14),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateStr,
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
                if (ticket['trip_id'] != null)
                  Text(
                    'مرتبطة برحلة',
                    style: TextStyle(color: Colors.blue[600], fontSize: 12),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
