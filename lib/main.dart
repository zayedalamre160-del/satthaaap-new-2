import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'core/services/app_lifecycle_handler.dart';
import 'config/router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'core/providers/app_settings_provider.dart';
import 'core/services/push_notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Handling a background message: ${message.messageId}');

  if (message.data.containsKey('is_background_notification')) {
    final title = message.data['title'];
    final body = message.data['body'];

    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
    );

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'high_importance_channel',
          'التنبيهات الهامة',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          playSound: true,
          icon: '@mipmap/ic_launcher',
        );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await flutterLocalNotificationsPlugin.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
    );
  }
}

void main() async {
  // ضمان التهيئة قبل أي شي
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Firebase
  try {
    await Firebase.initializeApp();

    // تهيئة Crashlytics - تسجيل الأخطاء تلقائياً
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    // التقاط الأخطاء غير المعالجة في Dart
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };

    debugPrint('✅ Firebase + Crashlytics initialized');
  } catch (e) {
    debugPrint('⚠️ Firebase initialization failed: $e');
  }

  // تهيئة Supabase
  try {
    debugPrint('🔄 Initializing Supabase...');
    debugPrint('   URL: ${AppConstants.supabaseUrl.isNotEmpty ? "SET" : "EMPTY"}');
    debugPrint('   Key: ${AppConstants.supabaseAnonKey.isNotEmpty ? "SET" : "EMPTY"}');
    
    if (AppConstants.supabaseUrl.isNotEmpty && AppConstants.supabaseAnonKey.isNotEmpty) {
      await Supabase.initialize(
        url: AppConstants.supabaseUrl,
        anonKey: AppConstants.supabaseAnonKey,
      );
      debugPrint('✅ Supabase initialized');
    } else {
      debugPrint('⚠️ Supabase credentials are empty! Check --dart-define values.');
    }
  } catch (e) {
    debugPrint('⚠️ Supabase initialization failed: $e');
  }

  // تهيئة Firebase Messaging ليعمل في الخلفية تماماً
  try {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('⚠️ Firebase Messaging setup failed: $e');
  }

  // تهيئة إعدادات الإشعارات
  try {
    await PushNotificationService().initialize();
  } catch (e) {
    debugPrint('⚠️ Error initializing push notifications in main: $e');
  }

  // تهيئة App Lifecycle Handler
  try {
    initAppLifecycleHandler();
  } catch (e) {
    debugPrint('⚠️ App Lifecycle Handler failed: $e');
  }

  // تشغيل التطبيق مع التقاط الأخطاء
  runZonedGuarded(
    () {
      // تخصيص شاشة الأخطاء لتكون احترافية بدل الشاشة الحمراء
      ErrorWidget.builder = (FlutterErrorDetails details) {
        return Material(
          child: Container(
            color: const Color(0xFF1A1A2E),
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.orange),
                  const SizedBox(height: 16),
                  const Text(
                    'حدث خطأ غير متوقع',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, decoration: TextDecoration.none),
                    textDirection: TextDirection.rtl,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'يرجى إعادة تشغيل التطبيق',
                    style: TextStyle(color: Colors.white70, fontSize: 14, decoration: TextDecoration.none),
                    textDirection: TextDirection.rtl,
                  ),
                ],
              ),
            ),
          ),
        );
      };
      runApp(const ProviderScope(child: HalaSatthaApp()));
    },
    (error, stack) {
      // إرسال الأخطاء غير المعالجة إلى Crashlytics
      try {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
      } catch (_) {
        debugPrint('❌ Unhandled error (Crashlytics unavailable): $error');
      }
    },
  );
}

/// Analytics observer لتتبع التنقل بين الشاشات تلقائياً
/// يتم تهيئتها بشكل كسول لتجنب الكراش إذا Firebase لم يتهيأ
FirebaseAnalytics? _firebaseAnalytics;
FirebaseAnalytics get firebaseAnalytics {
  _firebaseAnalytics ??= FirebaseAnalytics.instance;
  return _firebaseAnalytics!;
}

FirebaseAnalyticsObserver? _analyticsObserver;
FirebaseAnalyticsObserver get analyticsObserver {
  _analyticsObserver ??= FirebaseAnalyticsObserver(analytics: firebaseAnalytics);
  return _analyticsObserver!;
}

class HalaSatthaApp extends ConsumerWidget {
  const HalaSatthaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final appSettings = ref.watch(appSettingsProvider);

    return MaterialApp.router(
      title: 'ديسكافري',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: appSettings.themeMode,
      routerConfig: router,
      locale: appSettings.isArabic ? const Locale('ar') : const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: appSettings.isArabic
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: Column(
            children: [
              // بانر انقطاع الإنترنت
              StreamBuilder<List<ConnectivityResult>>(
                stream: Connectivity().onConnectivityChanged,
                builder: (context, snapshot) {
                  final results = snapshot.data ?? [];
                  final isOffline =
                      results.isNotEmpty &&
                      results.every((r) => r == ConnectivityResult.none);
                  if (!isOffline) return const SizedBox.shrink();
                  return Material(
                    child: Container(
                      width: double.infinity,
                      color: Colors.red.shade700,
                      padding: EdgeInsets.only(
                        top: MediaQuery.of(context).padding.top + 4,
                        bottom: 8,
                        left: 16,
                        right: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.wifi_off,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppLocalizations.of(context)?.noInternet ??
                                'لا يوجد اتصال بالإنترنت',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              Expanded(child: child!),
            ],
          ),
        );
      },
    );
  }
}
