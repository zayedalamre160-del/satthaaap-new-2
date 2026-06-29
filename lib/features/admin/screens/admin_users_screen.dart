import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../admin_controller.dart';

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsyncValue = ref.watch(allUsersProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('المستخدمين والسائقين'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(allUsersProvider);
            },
          ),
        ],
      ),
      body: usersAsyncValue.when(
        data: (users) {
          if (users.isEmpty) {
            return const Center(child: Text('لا يوجد مستخدمين.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                elevation: 2,
                color: AppTheme.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: AppTheme.radiusLarge,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: user['role'] == 'driver'
                        ? Colors.orange
                        : user['role'] == 'admin'
                        ? Colors.purple
                        : AppTheme.primaryBlue,
                    child: Icon(
                      user['role'] == 'driver'
                          ? Icons.local_shipping
                          : user['role'] == 'admin'
                          ? Icons.admin_panel_settings
                          : Icons.person,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    user['full_name'] ?? 'مستخدم بدون اسم',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        'الدور: ${user['role'] == 'driver' ? 'سائق' : user['role'] == 'admin' ? 'أدمن' : 'عميل'}',
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                      if (user['phone'] != null)
                        Text(
                          'الجوال: ${user['phone']}',
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      if (user['wallet_balance'] != null)
                        Text(
                          'الرصيد: ${user['wallet_balance']} ريال',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      _showDeleteDialog(
                        context,
                        ref,
                        user['id'],
                        user['full_name'] ?? 'هذا المستخدم',
                      );
                    },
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

  void _showDeleteDialog(
    BuildContext context,
    WidgetRef ref,
    String id,
    String name,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعطيل مستخدم'),
        content: Text(
          'هل أنت متأكد من رغبتك في تعطيل "$name" ومنعه من دخول التطبيق؟\nيمكن إعادة تفعيل الحساب لاحقاً من قاعدة البيانات إذا لزم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              ref.read(adminPanelProvider.notifier).deleteUser(id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('تم تعطيل المستخدم')));
            },
            child: const Text('تعطيل'),
          ),
        ],
      ),
    );
  }
}
