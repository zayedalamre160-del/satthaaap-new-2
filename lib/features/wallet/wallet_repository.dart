import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// نموذج عملية المحفظة
class WalletTransaction {
  final String id;
  final String userId;
  final double amount;
  final String type; // 'credit' | 'debit'
  final String description;
  final String? tripId;
  final DateTime createdAt;

  WalletTransaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.description,
    this.tripId,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      description: json['description'] as String? ?? '',
      tripId: json['trip_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'amount': amount,
      'type': type,
      'description': description,
      'trip_id': tripId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isCredit => type == 'credit';
  bool get isDebit => type == 'debit';
}

/// مستودع المحفظة
class WalletRepository {
  final _supabase = Supabase.instance.client;

  /// الحصول على رصيد المستخدم من جدول profiles
  Future<double> getBalance(String userId) async {
    try {
      debugPrint('💰 WalletRepository: Getting balance for user $userId');
      final response = await _supabase
          .from('profiles')
          .select('wallet_balance')
          .eq('id', userId)
          .single();

      final balance = (response['wallet_balance'] as num?)?.toDouble() ?? 0.0;
      debugPrint('💰 WalletRepository: Balance for $userId = $balance');
      return balance;
    } catch (e) {
      debugPrint('❌ WalletRepository: Error getting balance: $e');
      return 0.0;
    }
  }

  /// إضافة رصيد للمحفظة
  Future<bool> addBalance(
    String userId,
    double amount, {
    String? tripId,
    String description = 'إضافة رصيد',
  }) async {
    try {
      debugPrint('💰 WalletRepository: Adding $amount to user $userId');
      // محاولة استخدام RPC function أولاً
      try {
        await _supabase.rpc(
          'update_wallet_balance',
          params: {
            'p_user_id': userId,
            'p_amount': amount,
            'p_operation': 'add',
          },
        );
        debugPrint('✅ WalletRepository: Balance updated via RPC');
      } catch (rpcError) {
        debugPrint(
          '⚠️ WalletRepository: RPC failed ($rpcError), aborting safe update',
        );
        // الاعتماد على RPC فقط لتجنب Race Condition (تزامن العمليات)
        throw Exception('Failed to update balance safely via RPC: $rpcError');
      }

      // تسجيل العملية
      await _recordTransaction(
        userId: userId,
        amount: amount,
        type: 'credit',
        description: description,
        tripId: tripId,
      );

      debugPrint('✅ WalletRepository: Successfully added $amount');
      return true;
    } catch (e) {
      debugPrint('❌ WalletRepository: Error adding balance: $e');
      return false;
    }
  }

  /// خصم من المحفظة
  Future<bool> deductBalance(
    String userId,
    double amount, {
    String? tripId,
    String description = 'خصم رصيد',
  }) async {
    try {
      debugPrint('💰 WalletRepository: Deducting $amount from user $userId');
      // محاولة استخدام RPC function أولاً
      try {
        await _supabase.rpc(
          'update_wallet_balance',
          params: {
            'p_user_id': userId,
            'p_amount': amount,
            'p_operation': 'deduct',
          },
        );
        debugPrint('✅ WalletRepository: Balance deducted via RPC');
      } catch (rpcError) {
        debugPrint(
          '⚠️ WalletRepository: RPC failed ($rpcError), aborting safe deduct',
        );
        // الاعتماد على RPC فقط لتجنب Race Condition
        throw Exception('Failed to deduct balance safely via RPC: $rpcError');
      }

      // تسجيل العملية
      await _recordTransaction(
        userId: userId,
        amount: amount,
        type: 'debit',
        description: description,
        tripId: tripId,
      );

      debugPrint('✅ WalletRepository: Successfully deducted $amount');
      return true;
    } catch (e) {
      debugPrint('❌ WalletRepository: Error deducting balance: $e');
      return false;
    }
  }

  /// استرداد المبلغ عند إلغاء الرحلة
  Future<bool> refundTrip(String userId, double amount, String tripId) async {
    return await addBalance(
      userId,
      amount,
      tripId: tripId,
      description: 'استرداد مبلغ رحلة ملغية',
    );
  }

  /// تسجيل عملية المحفظة
  Future<void> _recordTransaction({
    required String userId,
    required double amount,
    required String type,
    required String description,
    String? tripId,
  }) async {
    try {
      debugPrint(
        '📝 WalletRepository: Recording transaction: userId=$userId, amount=$amount, type=$type',
      );
      await _supabase.from('wallet_transactions').insert({
        'user_id': userId,
        'amount': amount,
        'type': type,
        'description': description,
        'trip_id': tripId,
      });
      debugPrint('✅ WalletRepository: Transaction recorded successfully');
    } catch (e) {
      // فشل تسجيل العملية - لا نوقف العملية الرئيسية
      debugPrint('⚠️ WalletRepository: Failed to record transaction: $e');
    }
  }

  /// الحصول على سجل العمليات
  Future<List<WalletTransaction>> getTransactions(
    String userId, {
    int limit = 50,
  }) async {
    try {
      final response = await _supabase
          .from('wallet_transactions')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map((json) => WalletTransaction.fromJson(json))
          .toList();
    } catch (e) {
      return [];
    }
  }
}
