import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/enums/enums.dart';
import '../../core/services/push_notification_service.dart';
import 'auth_repository.dart';

/// Provider for AuthRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(Supabase.instance.client);
});

/// Auth State
class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final bool isInitialized; // NEW: لمعرفة إذا تم التحقق من الجلسة
  final UserRole? userRole;
  final Map<String, dynamic>? profile;
  final String? error;

  AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.isInitialized = false,
    this.userRole,
    this.profile,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    bool? isInitialized,
    UserRole? userRole,
    Map<String, dynamic>? profile,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isInitialized: isInitialized ?? this.isInitialized,
      userRole: userRole ?? this.userRole,
      profile: profile ?? this.profile,
      error: error,
    );
  }
}

/// Auth Controller
class AuthController extends Notifier<AuthState> {
  late final AuthRepository _repo;

  @override
  AuthState build() {
    _repo = ref.read(authRepositoryProvider);
    // بدء التحقق من الجلسة
    _checkCurrentUser();
    return AuthState(isLoading: true); // نبدأ بحالة تحميل
  }

  Future<void> _checkCurrentUser() async {
    debugPrint('🔐 AuthController: Checking current user...');

    try {
      // إعطاء وقت كافي لعرض شاشة البداية
      await Future.delayed(const Duration(milliseconds: 3000));

      if (_repo.isLoggedIn) {
        debugPrint(
          '🔐 AuthController: User is logged in: ${_repo.currentUser?.email}',
        );

        var profile = await _repo.getProfile(_repo.currentUser!.id);

        // If profile doesn't exist, try to create it from user metadata
        if (profile == null) {
          debugPrint('⚠️ Profile missing for user, attempting to create...');
          final user = _repo.currentUser!;
          final metadata = user.userMetadata ?? {};

          profile = await _repo.createProfile(
            userId: user.id,
            role: UserRole.fromString(metadata['role'] ?? 'customer'),
            fullName:
                metadata['full_name'] ?? user.email?.split('@').first ?? 'User',
            phone: metadata['phone'],
          );
        }

        if (profile != null) {
          if (profile['is_banned'] == true) {
            await _repo.signOut();
            state = state.copyWith(
              isLoading: false,
              isAuthenticated: false,
              isInitialized: true,
              error: 'تم تعطيل هذا الحساب من الإدارة.',
            );
            return;
          }

          final userRole = UserRole.fromString(profile['role']);

          state = state.copyWith(
            isLoading: false,
            isAuthenticated: true,
            isInitialized: true,
            userRole: userRole,
            profile: profile,
          );
          debugPrint(
            '✅ AuthController: User authenticated as ${userRole.name}',
          );

          // Re-initialize push notifications so the token gets tied to this user
          try {
            await PushNotificationService().initialize();
          } catch (e) {
            debugPrint(
              'Failed to initialize push notifications post-login: $e',
            );
          }
        } else {
          // Still couldn't create profile
          await _repo.signOut();
          state = state.copyWith(
            isLoading: false,
            isAuthenticated: false,
            isInitialized: true,
            error: 'فشل في إنشاء الملف الشخصي. يرجى المحاولة مرة أخرى.',
          );
        }
      } else {
        debugPrint('🔐 AuthController: No user logged in');
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: false,
          isInitialized: true,
        );
      }
    } catch (e) {
      debugPrint('❌ _checkCurrentUser error: $e');
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        isInitialized: true,
        error: e.toString(),
      );
    }
  }

  /// Refresh only the profile data (used after profile edits)
  Future<void> refreshProfile() async {
    final user = _repo.currentUser;
    if (user == null) return;

    try {
      final profile = await _repo.getProfile(user.id);
      if (profile != null) {
        state = state.copyWith(profile: profile);
      }
    } catch (e) {
      debugPrint('⚠️ AuthController: refreshProfile error: $e');
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required UserRole role,
    required String fullName,
    String? phone,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _repo.signUp(
        email: email,
        password: password,
        role: role,
        fullName: fullName,
        phone: phone,
      );

      // Check if user was created and logged in immediately
      if (response.user != null && response.session != null) {
        // User is logged in (email confirmation disabled in Supabase)
        await _checkCurrentUser();
      } else if (response.user != null && response.session == null) {
        // User created but needs email confirmation
        state = state.copyWith(
          isLoading: false,
          error: 'تم إنشاء الحساب! يرجى تأكيد البريد الإلكتروني للدخول.',
        );
      } else {
        state = state.copyWith(isLoading: false, error: 'فشل إنشاء الحساب');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repo.signIn(email: email, password: password);
      // تحميل البروفايل مباشرة بدون delay
      if (_repo.isLoggedIn) {
        var profile = await _repo.getProfile(_repo.currentUser!.id);
        if (profile == null) {
          final user = _repo.currentUser!;
          final metadata = user.userMetadata ?? {};
          profile = await _repo.createProfile(
            userId: user.id,
            role: UserRole.fromString(metadata['role'] ?? 'customer'),
            fullName:
                metadata['full_name'] ?? user.email?.split('@').first ?? 'User',
            phone: metadata['phone'],
          );
        }
        if (profile != null) {
          if (profile['is_banned'] == true) {
            await _repo.signOut();
            state = state.copyWith(
              isLoading: false,
              isAuthenticated: false,
              isInitialized: true,
              error: 'تم تعطيل هذا الحساب من الإدارة.',
            );
            return;
          }

          final userRole = UserRole.fromString(profile['role']);

          state = state.copyWith(
            isLoading: false,
            isAuthenticated: true,
            isInitialized: true,
            userRole: userRole,
            profile: profile,
          );
          return;
        }
      }
      state = state.copyWith(isLoading: false, error: 'فشل تسجيل الدخول');
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> signOut() async {
    // أولاً: إعادة تعيين الحالة فوراً لمنع ظهور الشاشة الرئيسية
    state = AuthState(isInitialized: true);
    // ثانياً: تسجيل الخروج من Supabase
    await _repo.signOut();
  }

  Future<void> updateProfile({
    String? fullName,
    String? phone,
    String? vehicleType,
    String? vehiclePlate,
  }) async {
    if (_repo.currentUser == null) return;
    state = state.copyWith(isLoading: true);
    try {
      await _repo.updateProfile(
        userId: _repo.currentUser!.id,
        fullName: fullName,
        phone: phone,
        vehicleType: vehicleType,
        vehiclePlate: vehiclePlate,
      );
      // Refresh profile
      final profile = await _repo.getProfile(_repo.currentUser!.id);
      state = state.copyWith(isLoading: false, profile: profile);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> setOnlineStatus(bool isOnline) async {
    if (_repo.currentUser == null) return;
    await _repo.setDriverOnlineStatus(_repo.currentUser!.id, isOnline);

    // Update local profile state to reflect the change
    if (state.profile != null) {
      final updatedProfile = Map<String, dynamic>.from(state.profile!);
      updatedProfile['is_online'] = isOnline;
      state = state.copyWith(profile: updatedProfile);
    }
  }

  Future<void> updateLocation(double lat, double lng) async {
    if (_repo.currentUser == null) return;
    await _repo.updateDriverLocation(
      userId: _repo.currentUser!.id,
      lat: lat,
      lng: lng,
    );

    // لا نقوم بتحديث الـ state.profile هنا لتجنب عمل refresh لكل Providers اللي تعتمد عليه
    // مثل driverRequestsProvider مما يسبب تجميد وتعليق غير منتهي للشاشة وبناء Streams مستمر!
  }

  /// حذف الحساب نهائياً
  Future<void> deleteAccount() async {
    final user = _repo.currentUser;
    if (user == null) return;
    
    state = state.copyWith(isLoading: true);
    try {
      await _repo.deleteAccount(user.id);
      state = AuthState(isInitialized: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }
}

/// Auth Controller Provider
final authControllerProvider = NotifierProvider<AuthController, AuthState>(() {
  return AuthController();
});
