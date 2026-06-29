import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../admin_controller.dart';
import 'package:intl/intl.dart';

class AdminFinancialsScreen extends ConsumerWidget {
  const AdminFinancialsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withdrawalsAsyncValue = ref.watch(withdrawalRequestsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('النظام المالي والمحافظ'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(withdrawalRequestsProvider);
            },
          ),
        ],
      ),
      body: withdrawalsAsyncValue.when(
        data: (requests) {
          if (requests.isEmpty) {
            return const Center(
              child: Text('لا توجد عمليات ماليّة أو طلبات سحب.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final req = requests[index];
              final user = req['user'];
              final status = req['status'];
              final amount = req['amount'];
              final iban = req['iban'];
              final bankName = req['bank_name'] ?? 'غير محدد';
              final createdAt = DateTime.tryParse(req['created_at'] ?? '');
              final formattedDate = createdAt != null
                  ? DateFormat('yyyy/MM/dd hh:mm a').format(createdAt)
                  : 'غير معروف';

              return Card(
                elevation: 2,
                color: AppTheme.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: AppTheme.radiusLarge,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'المبلغ المطلوب: $amount ريال',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.green,
                            ),
                          ),
                          _buildStatusBadge(status),
                        ],
                      ),
                      const Divider(),
                      if (user != null)
                        Text(
                          'صاحب الطلب: ${user['full_name']} (الرصيد: ${user['wallet_balance'] ?? 0})',
                        ),
                      if (user != null && user['phone'] != null)
                        Text('الجوال: ${user['phone']}'),
                      const SizedBox(height: 8),
                      Text('البنك: $bankName'),
                      Text('رقم الايبان: $iban'),
                      const SizedBox(height: 4),
                      Text(
                        'تاريخ الطلب: $formattedDate',
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),

                      if (status == 'pending') ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                onPressed: () {
                                  _showRejectDialog(context, ref, req['id']);
                                },
                                child: const Text('رفض'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                ),
                                onPressed: () {
                                  _showApproveDialog(
                                    context,
                                    ref,
                                    req['id'],
                                    amount,
                                  );
                                },
                                child: const Text('موافقة واعتماد'),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (status != 'pending' &&
                          req['admin_note'] != null &&
                          req['admin_note'].toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            'ملاحظة الإدارة: ${req['admin_note']}',
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),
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

  Widget _buildStatusBadge(String status) {
    Color color;
    String text;
    switch (status) {
      case 'pending':
        color = Colors.orange;
        text = 'قيد الانتظار';
        break;
      case 'approved':
      case 'completed':
        color = Colors.green;
        text = 'مكتمل';
        break;
      case 'rejected':
      default:
        color = Colors.red;
        text = 'مرفوض';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  void _showRejectDialog(BuildContext context, WidgetRef ref, String id) {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رفض العملية'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('يرجى كتابة سبب الرفض ليظهر للمستخدم:'),
            const SizedBox(height: 8),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                hintText: 'مثال: خطأ في الايبان',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              ref
                  .read(adminPanelProvider.notifier)
                  .rejectWithdrawal(id, noteController.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('تأكيد الرفض'),
          ),
        ],
      ),
    );
  }

  void _showApproveDialog(
    BuildContext context,
    WidgetRef ref,
    String id,
    num amount,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد التحويل المالي'),
        content: Text(
          'هل قمت بتحويل مبلغ ($amount) ريال فعلياً لحساب السائق المذكور؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () {
              ref.read(adminPanelProvider.notifier).approveWithdrawal(id);
              Navigator.pop(ctx);
            },
            child: const Text('نعم، تم التحويل'),
          ),
        ],
      ),
    );
  }
}
