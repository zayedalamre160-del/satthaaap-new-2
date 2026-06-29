import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'wallet_repository.dart';

/// حالة المحفظة
class WalletState {
  final double balance;
  final List<WalletTransaction> transactions;
  final bool isLoading;
  final String? error;

  const WalletState({
    this.balance = 0.0,
    this.transactions = const [],
    this.isLoading = false,
    this.error,
  });

  WalletState copyWith({
    double? balance,
    List<WalletTransaction>? transactions,
    bool? isLoading,
    String? error,
  }) {
    return WalletState(
      balance: balance ?? this.balance,
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// متحكم المحفظة
class WalletController extends Notifier<WalletState> {
  final _repository = WalletRepository();

  @override
  WalletState build() {
    // تحميل الرصيد تلقائياً عند بناء المتحكم
    _autoLoadBalance();
    return const WalletState();
  }

  /// تحميل الرصيد تلقائياً عند بناء المتحكم
  Future<void> _autoLoadBalance() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final balance = await _repository.getBalance(userId);
      final transactions = await _repository.getTransactions(userId);

      state = state.copyWith(
        balance: balance,
        transactions: transactions,
        isLoading: false,
      );
    } catch (e) {
      // تجاهل الخطأ في التحميل التلقائي - سيتم المحاولة مرة أخرى
      debugPrint('⚠️ WalletController: Auto-load failed: $e');
    }
  }

  /// تحميل رصيد المحفظة
  Future<void> loadBalance() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    state = state.copyWith(isLoading: true);

    try {
      final balance = await _repository.getBalance(userId);
      final transactions = await _repository.getTransactions(userId);

      state = state.copyWith(
        balance: balance,
        transactions: transactions,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// إضافة رصيد
  Future<bool> addBalance(
    double amount, {
    String? tripId,
    String? description,
  }) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return false;

    final success = await _repository.addBalance(
      userId,
      amount,
      tripId: tripId,
      description: description ?? 'إضافة رصيد',
    );

    if (success) {
      await loadBalance();
    }

    return success;
  }

  /// خصم من الرصيد
  Future<bool> deductBalance(
    double amount, {
    String? tripId,
    String? description,
  }) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return false;

    final success = await _repository.deductBalance(
      userId,
      amount,
      tripId: tripId,
      description: description ?? 'دفع',
    );

    if (success) {
      await loadBalance();
    }

    return success;
  }

  /// استرداد مبلغ رحلة
  Future<bool> refundTrip(double amount, String tripId) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return false;

    final success = await _repository.refundTrip(userId, amount, tripId);

    if (success) {
      await loadBalance();
    }

    return success;
  }

  /// الحصول على الرصيد الحالي
  double get currentBalance => state.balance;

  /// هل يوجد رصيد كافٍ؟
  bool hasEnoughBalance(double amount) => state.balance >= amount;

  /// حساب المبلغ المتبقي للدفع
  double calculateRemainingAmount(double totalAmount) {
    if (state.balance >= totalAmount) {
      return 0;
    }
    return totalAmount - state.balance;
  }

  /// حساب المبلغ المستخدم من المحفظة
  double calculateWalletUsage(double totalAmount) {
    if (state.balance >= totalAmount) {
      return totalAmount;
    }
    return state.balance;
  }
}

/// Provider للمحفظة
final walletControllerProvider =
    NotifierProvider<WalletController, WalletState>(() {
      return WalletController();
    });
