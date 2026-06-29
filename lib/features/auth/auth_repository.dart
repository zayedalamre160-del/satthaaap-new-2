import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import '../../core/enums/enums.dart';

/// Repository for authentication and user profile operations
class AuthRepository {
  final SupabaseClient _client;

  AuthRepository(this._client);

  /// Get current user
  User? get currentUser => _client.auth.currentUser;

  /// Check if user is logged in
  bool get isLoggedIn => currentUser != null;

  /// Sign Up with Email
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required UserRole role,
    required String fullName,
    String? phone,
  }) async {
    // Pass role and name via metadata - the database trigger will create the profile
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'role': role.toDbString(), 'full_name': fullName},
      // Don't require email confirmation for testing
      emailRedirectTo: null,
    );

    // Update phone if provided (after profile is auto-created by trigger)
    if (response.user != null && phone != null && phone.isNotEmpty) {
      // Wait a moment for the trigger to complete
      await Future.delayed(const Duration(milliseconds: 500));
      try {
        await _client
            .from('profiles')
            .update({'phone': phone})
            .eq('id', response.user!.id);
      } catch (e) {
        // Ignore if profile doesn't exist yet
      }
    }

    return response;
  }

  /// Sign In with Email
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Sign Out
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Get user profile
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    final current = currentUser;
    if (current != null && current.id == userId) {
      final response = await _client.rpc('get_my_profile');
      if (response == null) return null;
      return Map<String, dynamic>.from(response as Map);
    }

    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return response;
  }

  /// Create profile for existing auth user (when profile was deleted)
  Future<Map<String, dynamic>?> createProfile({
    required String userId,
    required UserRole role,
    required String fullName,
    String? phone,
  }) async {
    debugPrint('🔧 AuthRepository: Creating profile for user $userId');
    try {
      await _client.from('profiles').insert({
        'id': userId,
        'role': role.toDbString(),
        'full_name': fullName,
        'phone': phone,
        'is_online': false,
      });
      debugPrint('✅ AuthRepository: Profile created successfully');
      return await getProfile(userId);
    } catch (e) {
      debugPrint('❌ AuthRepository: Error creating profile: $e');
      rethrow;
    }
  }

  /// Get current user's role
  Future<UserRole?> getCurrentUserRole() async {
    if (currentUser == null) return null;
    final profile = await getProfile(currentUser!.id);
    if (profile == null) return null;
    return UserRole.fromString(profile['role']);
  }

  /// Update profile
  Future<void> updateProfile({
    required String userId,
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? vehicleType,
    String? vehiclePlate,
  }) async {
    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (fullName != null) updates['full_name'] = fullName;
    if (phone != null) updates['phone'] = phone;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
    if (vehicleType != null) updates['vehicle_type'] = vehicleType;
    if (vehiclePlate != null) updates['vehicle_plate'] = vehiclePlate;

    await _client.from('profiles').update(updates).eq('id', userId);
  }

  /// Update driver location in profile
  Future<void> updateDriverLocation({
    required String userId,
    required double lat,
    required double lng,
  }) async {
    try {
      await _client
          .from('profiles')
          .update({
            'lat': lat,
            'lng': lng,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);
      debugPrint('📍 AuthRepository: Driver location updated ($lat, $lng)');
    } catch (e) {
      debugPrint('❌ AuthRepository: Error updating driver location: $e');
    }
  }

  /// Update driver online status using RPC function
  /// يستخدم Database Function مع SECURITY DEFINER لتجاوز RLS
  Future<void> setDriverOnlineStatus(
    String userId,
    bool isOnline, {
    String? tripId,
  }) async {
    debugPrint(
      '🔄 AuthRepository: Setting driver $userId online status to $isOnline',
    );
    try {
      // محاولة استخدام RPC function أولاً
      await _client.rpc(
        'set_driver_online',
        params: {
          'p_driver_id': userId,
          'p_is_online': isOnline,
          'p_trip_id': tripId,
        },
      );
      debugPrint(
        '✅ AuthRepository: Driver online status updated successfully via RPC',
      );
    } catch (rpcError) {
      debugPrint('❌ AuthRepository: RPC failed while updating driver status: $rpcError');
      rethrow;
    }
  }

  /// Listen to auth state changes
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// حذف حساب المستخدم - مطلوب من Apple و Google للنشر
  Future<void> deleteAccount(String userId) async {
    debugPrint('🗑️ AuthRepository: Deleting account for user $userId');

    final session = _client.auth.currentSession;
    final accessToken = session?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('لا توجد جلسة صالحة لحذف الحساب');
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.supabaseUrl}/functions/v1/delete-account'),
        headers: {
          'Content-Type': 'application/json',
          'apikey': AppConstants.supabaseAnonKey,
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({'userId': userId}),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('فشل حذف الحساب: ${response.body}');
      }

      await _client.auth.signOut();
      debugPrint('✅ AuthRepository: Account deleted securely via Edge Function');
    } catch (e) {
      debugPrint('❌ AuthRepository: Error deleting account: $e');
      rethrow;
    }
  }
}
