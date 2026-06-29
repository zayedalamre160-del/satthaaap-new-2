import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../enums/enums.dart';

/// App Lifecycle Handler - يتعامل مع أحداث دورة حياة التطبيق
/// يستخدم لإلغاء الطلبات المعلقة عند إغلاق التطبيق في الخلفية
class AppLifecycleHandler extends WidgetsBindingObserver {
  final SupabaseClient _client;
  String? _pendingTripId;
  UserRole? _userRole;

  AppLifecycleHandler(this._client);

  /// تعيين الرحلة المعلقة للمراقبة
  void setPendingTrip(String? tripId) {
    _pendingTripId = tripId;
    debugPrint('📱 AppLifecycleHandler: Pending trip set to $tripId');
  }

  /// تعيين معلومات المستخدم
  void setUser(String? userId, UserRole? role) {
    // userId محفوظ للاستخدام المستقبلي
    debugPrint('📱 AppLifecycleHandler: User set to $userId, role: $role');
    _userRole = role;
  }

  /// مسح الرحلة المعلقة
  void clearPendingTrip() {
    _pendingTripId = null;
    debugPrint('📱 AppLifecycleHandler: Pending trip cleared');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('📱 AppLifecycleHandler: App state changed to $state');

    switch (state) {
      case AppLifecycleState.paused:
        // التطبيق ذهب للخلفية
        _handleAppPaused();
        break;
      case AppLifecycleState.resumed:
        // التطبيق رجع للمقدمة
        _handleAppResumed();
        break;
      case AppLifecycleState.detached:
        // التطبيق سيتم إغلاقه
        _handleAppDetached();
        break;
      default:
        break;
    }
  }

  /// عند ذهاب التطبيق للخلفية
  void _handleAppPaused() {
    // إذا كان هناك طلب معلق (pending) للعميل، نلغيه
    if (_pendingTripId != null && _userRole == UserRole.customer) {
      _cancelPendingTrip();
    }
  }

  /// عند رجوع التطبيق
  void _handleAppResumed() {
    // يمكن إضافة منطق للتحقق من حالة الرحلة هنا
    debugPrint('📱 AppLifecycleHandler: App resumed');
  }

  /// عند إغلاق التطبيق
  void _handleAppDetached() {
    // التطبيق سيتم إغلاقه - نحاول إلغاء الطلب المعلق
    if (_pendingTripId != null && _userRole == UserRole.customer) {
      _cancelPendingTrip();
    }
  }

  /// إلغاء الطلب المعلق
  Future<void> _cancelPendingTrip() async {
    if (_pendingTripId == null) return;

    debugPrint(
      '📱 AppLifecycleHandler: Cancelling pending trip $_pendingTripId',
    );

    try {
      // تحقق من أن الرحلة لا تزال pending
      final trip = await _client
          .from('trips')
          .select('status')
          .eq('id', _pendingTripId!)
          .maybeSingle();

      if (trip != null && trip['status'] == 'pending') {
        // إلغاء الرحلة
        await _client
            .from('trips')
            .update({
              'status': 'cancelled_by_customer',
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', _pendingTripId!);

        debugPrint(
          '✅ AppLifecycleHandler: Pending trip cancelled successfully',
        );
      }
    } catch (e) {
      debugPrint('❌ AppLifecycleHandler: Error cancelling trip: $e');
    }

    _pendingTripId = null;
  }

  /// تسجيل الـ handler
  void register() {
    WidgetsBinding.instance.addObserver(this);
    debugPrint('📱 AppLifecycleHandler: Registered');
  }

  /// إلغاء تسجيل الـ handler
  void unregister() {
    WidgetsBinding.instance.removeObserver(this);
    debugPrint('📱 AppLifecycleHandler: Unregistered');
  }
}

/// Riverpod Provider for AppLifecycleHandler.
/// Use ref.read(appLifecycleProvider) to access the handler.
final appLifecycleProvider = Provider<AppLifecycleHandler>((ref) {
  final handler = AppLifecycleHandler(Supabase.instance.client);
  handler.register();
  ref.onDispose(() => handler.unregister());
  return handler;
});

/// Legacy global accessor for non-Riverpod contexts.
/// Prefer using appLifecycleProvider when possible.
AppLifecycleHandler? appLifecycleHandler;

void initAppLifecycleHandler() {
  appLifecycleHandler = AppLifecycleHandler(Supabase.instance.client);
  appLifecycleHandler!.register();
}

void disposeAppLifecycleHandler() {
  appLifecycleHandler?.unregister();
  appLifecycleHandler = null;
}
