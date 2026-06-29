import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:in_app_review/in_app_review.dart';

import '../../../features/auth/auth_controller.dart';
import '../../../features/auth/edit_profile_screen.dart';
import '../../wallet/wallet_controller.dart';
import '../../support/screens/support_tickets_screen.dart';
import '../../notifications/notification_history_screen.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_settings_provider.dart';
import '../../../core/widgets/legal_pages.dart';
import 'withdrawal_request_screen.dart';

/// Customer Account Screen with Wallet Integration
class CustomerAccountScreen extends ConsumerStatefulWidget {
  const CustomerAccountScreen({super.key});

  @override
  ConsumerState<CustomerAccountScreen> createState() =>
      _CustomerAccountScreenState();
}

class _CustomerAccountScreenState extends ConsumerState<CustomerAccountScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // تحميل رصيد المحفظة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletControllerProvider.notifier).loadBalance();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // إعادة تحميل الرصيد عند العودة للتطبيق
    if (state == AppLifecycleState.resumed) {
      ref.read(walletControllerProvider.notifier).loadBalance();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final walletState = ref.watch(walletControllerProvider);
    final appSettings = ref.watch(appSettingsProvider);
    final profile = authState.profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(appSettings.isArabic ? 'حسابي' : 'My Account'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Card
          Card(
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                ).then((_) {
                  // إعادة تحميل البيانات بعد العودة
                  setState(() {});
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppTheme.primaryBlue.withValues(
                        alpha: 0.1,
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 32,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile?['full_name'] ??
                                (appSettings.isArabic ? 'مستخدم' : 'User'),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (profile?['phone'] != null &&
                              profile!['phone'].toString().isNotEmpty)
                            Text(
                              profile['phone'],
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          Text(
                            profile?['email'] ??
                                Supabase
                                    .instance
                                    .client
                                    .auth
                                    .currentUser
                                    ?.email ??
                                '',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.edit,
                      size: 20,
                      color: AppTheme.primaryBlue,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Wallet Card - Enhanced
          Card(
            color: AppTheme.successGreen.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen,
                          borderRadius: AppTheme.radiusMedium,
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appSettings.isArabic
                                  ? 'رصيد المحفظة'
                                  : 'Wallet Balance',
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            Text(
                              '${walletState.balance.toStringAsFixed(0)} ${appSettings.isArabic ? 'درهم' : 'AED'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 28,
                                color: AppTheme.successGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Refresh button removed
                    ],
                  ),
                  if (walletState.balance > 0) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    Text(
                      appSettings.isArabic
                          ? 'سيتم استخدام الرصيد تلقائياً عند الدفع'
                          : 'Balance will be used automatically for payments',
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const WithdrawalRequestScreen(),
                            ),
                          ).then((_) {
                            // إعادة تحميل الرصيد بعد العودة
                            ref
                                .read(walletControllerProvider.notifier)
                                .loadBalance();
                          });
                        },
                        icon: const Icon(Icons.account_balance, size: 18),
                        label: Text(
                          appSettings.isArabic
                              ? 'استرجاع الرصيد إلى حسابك البنكي'
                              : 'Withdraw Balance to Bank Account',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.successGreen,
                          side: BorderSide(
                            color: AppTheme.successGreen.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Transaction History Section
          if (walletState.transactions.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                appSettings.isArabic ? 'آخر العمليات' : 'Recent Transactions',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Card(
              child: Column(
                children: walletState.transactions.take(5).map((tx) {
                  final isCredit = tx.type == 'credit';
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCredit
                          ? Colors.green[100]
                          : Colors.red[100],
                      child: Icon(
                        isCredit ? Icons.add : Icons.remove,
                        color: isCredit ? Colors.green : Colors.red,
                      ),
                    ),
                    title: Text(tx.description),
                    subtitle: Text(
                      _formatDate(tx.createdAt),
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Text(
                      '${isCredit ? '+' : '-'}${tx.amount.toStringAsFixed(0)} ${appSettings.isArabic ? 'درهم' : 'AED'}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isCredit ? Colors.green : Colors.red,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Empty state for wallet
          if (walletState.balance == 0 &&
              walletState.transactions.isEmpty &&
              !walletState.isLoading)
            Card(
              color: AppTheme.cardBg,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 48,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      appSettings.isArabic
                          ? 'لا يوجد رصيد في المحفظة'
                          : 'No balance in wallet',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      appSettings.isArabic
                          ? 'عند إلغاء رحلة مدفوعة، سيتم إضافة المبلغ هنا'
                          : 'When a paid trip is cancelled, the amount will be added here',
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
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
                            const SupportTicketsScreen(userType: 'customer'),
                      ),
                    );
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
                    'حول ديسكافري',
                    'تطبيق ديسكافري - خدمة سطحات الإنقاذ على الطريق.\n\nالإصدار: 1.0.0\n\nمصمم لتقديم أفضل تجربة في طلب خدمات السحب والنقل.',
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
                    final String appLink = appSettings.isArabic
                        ? 'حمّل تطبيق ديسكافري للإنقاذ على الطريق الآن: https://play.google.com/store/apps/details?id=com.discovery.towing'
                        : 'Download Discovery Roadside Assistance app now: https://play.google.com/store/apps/details?id=com.discovery.towing';
                    SharePlus.instance.share(ShareParams(text: appLink));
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
                      // Fallback to store page if in-app review is not available
                      // NOTE: Replace with your actual App Store ID after publishing
                      inAppReview.openStoreListing(
                        appStoreId: 'com.discovery.towing',
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.chat, color: Colors.green),
                  title: Text(
                    appSettings.isArabic
                        ? 'تواصل معنا عبر واتساب'
                        : 'Contact us via WhatsApp',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final url = AppConstants.buildSupportWhatsappUri(
                      appSettings.isArabic
                          ? 'مرحباً، أحتاج مساعدة في تطبيق ديسكافري'
                          : 'Hello, I need help with the Discovery app',
                    );

                    if (url == null) {
                      if (!context.mounted) return;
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
                _showDeleteAccountDialog(ref, appSettings.isArabic),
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

  void _showDeleteAccountDialog(WidgetRef ref, bool isArabic) {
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
                if (mounted) context.go('/login');
              } catch (e) {
                if (mounted) {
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

  void _showInfoDialog(String title, String content) {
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
