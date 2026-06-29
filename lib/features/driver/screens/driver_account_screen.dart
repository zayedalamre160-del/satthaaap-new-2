import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:in_app_review/in_app_review.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_settings_provider.dart';
import '../../../core/widgets/legal_pages.dart';
import '../../../features/auth/auth_controller.dart';
import '../../../features/auth/edit_profile_screen.dart';
import '../../support/screens/support_tickets_screen.dart';
import '../../notifications/notification_history_screen.dart';
import 'cargo_type_screen.dart';
import 'driver_ratings_screen.dart';

/// Driver Account Screen
class DriverAccountScreen extends ConsumerWidget {
  const DriverAccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appSettings = ref.watch(appSettingsProvider);
    final profile = ref.watch(authControllerProvider).profile;

    // Parse selected vehicle types for display
    final vehicleTypeStr = profile?['vehicle_type'] as String? ?? '';
    final vehicleTypes = vehicleTypeStr.isNotEmpty
        ? vehicleTypeStr.split(',').map((e) => e.trim()).toList()
        : <String>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(appSettings.isArabic ? 'حسابي' : 'My Account'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppTheme.primaryBlue.withValues(
                      alpha: 0.2,
                    ),
                    child: Icon(
                      Icons.local_shipping,
                      size: 40,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile?['full_name'] ??
                        (appSettings.isArabic ? 'سائق' : 'Driver'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    profile?['phone'] ?? '',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (profile?['vehicle_plate'] != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.cardBorder),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        profile?['vehicle_plate'] ?? '',
                        style: const TextStyle(fontSize: 12),
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Cargo Type Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CargoTypeScreen()),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.local_shipping,
                            color: Colors.orange,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appSettings.isArabic
                                    ? 'نوع الحمولة'
                                    : 'Cargo Type',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                vehicleTypes.isEmpty
                                    ? 'لم يتم تحديد نوع الحمولة بعد'
                                    : '${vehicleTypes.length} نوع محدد',
                                style: TextStyle(
                                  color: vehicleTypes.isEmpty
                                      ? AppTheme.errorRed
                                      : AppTheme.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ),
                    // Show selected types as chips
                    if (vehicleTypes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: vehicleTypes.map((type) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            child: Text(
                              type,
                              style: TextStyle(
                                color: AppTheme.primaryBlue,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Dynamic Earnings
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: Supabase.instance.client
                .from('trips')
                .stream(primaryKey: ['id'])
                .eq(
                  'driver_id',
                  Supabase.instance.client.auth.currentUser?.id ?? '',
                ),
            builder: (context, snapshot) {
              double earnings = 0;
              if (snapshot.hasData && snapshot.data != null) {
                for (var trip in snapshot.data!) {
                  if (trip['status'] == 'completed') {
                    earnings += ((trip['price'] as num?)?.toDouble() ?? 0);
                  }
                }
              }
              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.monetization_on,
                    color: Colors.amber,
                  ),
                  title: Text(
                    appSettings.isArabic ? 'إجمالي الأرباح' : 'Total Earnings',
                  ),
                  trailing: snapshot.connectionState == ConnectionState.waiting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          '${earnings.toStringAsFixed(0)} ${appSettings.isArabic ? 'درهم' : 'AED'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.green,
                          ),
                        ),
                ),
              );
            },
          ),
          // Settings and Support Options
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.support_agent,
                    color: AppTheme.primaryBlue,
                  ),
                  title: Text(
                    appSettings.isArabic
                        ? 'مركز الدعم الفني والشكاوى'
                        : 'Support & Complaints',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const SupportTicketsScreen(userType: 'driver'),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.star, color: Colors.amber),
                  title: Text(appSettings.isArabic ? 'تقييماتي' : 'My Ratings'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    final userId =
                        Supabase.instance.client.auth.currentUser?.id;
                    if (userId != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DriverRatingsScreen(
                            driverId: userId,
                            driverName: profile?['full_name'] ?? 'سائق',
                          ),
                        ),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.notifications_outlined,
                    color: Colors.deepOrange,
                  ),
                  title: Text(
                    appSettings.isArabic
                        ? 'سجل الإشعارات'
                        : 'Notifications History',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationHistoryScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.edit, color: AppTheme.primaryBlue),
                  title: Text(
                    appSettings.isArabic
                        ? 'تعديل البيانات الشخصية'
                        : 'Edit Profile',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.dark_mode, color: Colors.purple),
                  title: Text(
                    appSettings.isArabic ? 'الوضع الليلي' : 'Dark Mode',
                  ),
                  trailing: Switch(
                    value: appSettings.isDarkMode,
                    onChanged: (val) {
                      ref.read(appSettingsProvider.notifier).toggleTheme();
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language, color: Colors.green),
                  title: Text(
                    appSettings.isArabic ? 'اللغة (Language)' : 'Language',
                  ),
                  trailing: Text(
                    appSettings.isArabic ? 'العربية' : 'English',
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      builder: (context) {
                        return SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: const Text(
                                  '🇸🇦',
                                  style: TextStyle(fontSize: 24),
                                ),
                                title: const Text('العربية'),
                                trailing: appSettings.isArabic
                                    ? const Icon(
                                        Icons.check,
                                        color: AppTheme.successGreen,
                                      )
                                    : null,
                                onTap: () {
                                  ref
                                      .read(appSettingsProvider.notifier)
                                      .setLanguage('ar');
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Text(
                                  '🇺🇸',
                                  style: TextStyle(fontSize: 24),
                                ),
                                title: const Text('English'),
                                trailing: !appSettings.isArabic
                                    ? const Icon(
                                        Icons.check,
                                        color: AppTheme.successGreen,
                                      )
                                    : null,
                                onTap: () {
                                  ref
                                      .read(appSettingsProvider.notifier)
                                      .setLanguage('en');
                                  Navigator.pop(context);
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.contact_support,
                    color: Colors.orange,
                  ),
                  title: Text(
                    appSettings.isArabic ? 'تواصل معنا' : 'Contact Us',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final url = AppConstants.buildSupportWhatsappUri(
                      appSettings.isArabic
                          ? 'مرحباً، أنا سائق في تطبيق ديسكافري وأحتاج مساعدة'
                          : 'Hello, I am a driver on Discovery app and need help',
                    );

                    if (url == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appSettings.isArabic
                                ? 'رقم واتساب للدعم غير مُعد بعد'
                                : 'Support WhatsApp number is not configured yet',
                          ),
                        ),
                      );
                      return;
                    }

                    if (await canLaunchUrl(url)) {
                      await launchUrl(
                        url,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // About & Legal Section
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.privacy_tip, color: AppTheme.primaryBlue),
                  title: Text(
                    appSettings.isArabic ? 'سياسة الخصوصية' : 'Privacy Policy',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => openPrivacyPolicy(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description, color: Colors.teal),
                  title: Text(
                    appSettings.isArabic
                        ? 'الشروط والأحكام'
                        : 'Terms & Conditions',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => openTermsOfService(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.info_outline,
                    color: AppTheme.warningAmber,
                  ),
                  title: Text(
                    appSettings.isArabic ? 'حول التطبيق' : 'About App',
                  ),
                  trailing: const Text(
                    'v1.0.0',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                  onTap: () => _showInfoDialog(
                    context,
                    'حول ديسكافري',
                    'تطبيق ديسكافري - خدمة سطحات الإنقاذ على الطريق.\n\nالإصدار: 1.0.0',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.share, color: Colors.indigo),
                  title: Text(
                    appSettings.isArabic ? 'مشاركة التطبيق' : 'Share App',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    SharePlus.instance.share(
                      ShareParams(
                        text: appSettings.isArabic
                            ? 'حمّل تطبيق ديسكافري لخدمات السطحات والإنقاذ على الطريق! https://play.google.com/store/apps/details?id=com.discovery.towing'
                            : 'Download Discovery Towing App for roadside assistance! https://play.google.com/store/apps/details?id=com.discovery.towing',
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.star_rate, color: Colors.amber),
                  title: Text(
                    appSettings.isArabic ? 'تقييم التطبيق' : 'Rate App',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final InAppReview inAppReview = InAppReview.instance;
                    if (await inAppReview.isAvailable()) {
                      inAppReview.requestReview();
                    } else {
                      inAppReview.openStoreListing(
                        appStoreId: 'com.discovery.towing',
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Logout Button
          ElevatedButton.icon(
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout),
            label: Text(appSettings.isArabic ? 'تسجيل الخروج' : 'Logout'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
            ),
          ),
          const SizedBox(height: 16),

          // Delete Account Button
          TextButton.icon(
            onPressed: () =>
                _showDeleteAccountDialog(context, ref, appSettings.isArabic),
            icon: const Icon(Icons.delete_forever, size: 18),
            label: Text(
              appSettings.isArabic ? 'حذف الحساب نهائياً' : 'Delete Account',
              style: const TextStyle(fontSize: 13),
            ),
            style: TextButton.styleFrom(foregroundColor: Colors.grey),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          content,
          style: TextStyle(color: AppTheme.textSecondary, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('حسناً', style: TextStyle(color: AppTheme.primaryBlue)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(
    BuildContext context,
    WidgetRef ref,
    bool isArabic,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isArabic ? 'حذف الحساب' : 'Delete Account',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من حذف حسابك نهائياً؟\n\nسيتم حذف جميع بياناتك ولا يمكن التراجع عن هذا الإجراء.'
              : 'Are you sure you want to permanently delete your account?\n\nAll your data will be deleted and this action cannot be undone.',
          style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              isArabic ? 'إلغاء' : 'Cancel',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(authControllerProvider.notifier).deleteAccount();
                if (context.mounted) context.go('/login');
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isArabic
                            ? 'فشل حذف الحساب: $e'
                            : 'Failed to delete account: $e',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
            ),
            child: Text(isArabic ? 'حذف نهائي' : 'Delete'),
          ),
        ],
      ),
    );
  }
}
