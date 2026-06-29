import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/shimmer_loading.dart';
import '../../core/utils/extensions.dart';

/// شاشة سجل الإشعارات
class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({super.key});

  @override
  State<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;

      final response = await Supabase.instance.client
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      setState(() {
        _notifications = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsRead(String notifId) async {
    try {
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notifId);

      setState(() {
        final idx = _notifications.indexWhere((n) => n['id'] == notifId);
        if (idx != -1) {
          _notifications[idx] = {..._notifications[idx], 'is_read': true};
        }
      });
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;

      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);

      setState(() {
        _notifications = _notifications
            .map((n) => {...n, 'is_read': true})
            .toList();
      });
    } catch (e) {
      debugPrint('Error marking all as read: $e');
    }
  }

  IconData _getNotifIcon(String? type) {
    switch (type) {
      case 'trip':
        return Icons.local_shipping;
      case 'payment':
        return Icons.payment;
      case 'promo':
        return Icons.local_offer;
      case 'system':
        return Icons.settings;
      case 'rating':
        return Icons.star;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotifColor(String? type) {
    switch (type) {
      case 'trip':
        return AppTheme.primaryBlue;
      case 'payment':
        return AppTheme.successGreen;
      case 'promo':
        return Colors.orange;
      case 'system':
        return Colors.purple;
      case 'rating':
        return Colors.amber;
      default:
        return AppTheme.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications
        .where((n) => n['is_read'] != true)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('الإشعارات', 'Notifications')),
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: _markAllAsRead,
              icon: const Icon(Icons.done_all, size: 18),
              label: Text(context.tr('قراءة الكل', 'Mark all read'), style: const TextStyle(fontSize: 12)),
            ),
        ],
      ),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: ShimmerList(itemCount: 6),
            )
          : _notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('لا توجد إشعارات', 'No notifications'),
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 16),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _notifications.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final notif = _notifications[index];
                  final isRead = notif['is_read'] == true;
                  final type = notif['type'] as String?;
                  final createdAt = DateTime.tryParse(
                    notif['created_at'] ?? '',
                  );

                  return Card(
                    color: isRead
                        ? null
                        : AppTheme.primaryBlue.withValues(alpha: 0.05),
                    child: ListTile(
                      onTap: () {
                        if (!isRead) _markAsRead(notif['id']);
                      },
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _getNotifColor(type).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getNotifIcon(type),
                          color: _getNotifColor(type),
                          size: 22,
                        ),
                      ),
                      title: Text(
                        notif['title'] ?? 'إشعار',
                        style: TextStyle(
                          fontWeight: isRead
                              ? FontWeight.normal
                              : FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (notif['body'] != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              notif['body'],
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (createdAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              _formatTime(createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: !isRead
                          ? Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: AppTheme.primaryBlue,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
    );
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';

    return '${date.day}/${date.month}/${date.year}';
  }
}
