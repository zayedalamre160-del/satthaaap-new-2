import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/enums.dart';
import '../../../core/services/app_lifecycle_handler.dart';
import '../../trip/trip_controller.dart';
import '../../wallet/wallet_controller.dart';
import 'customer_tracking_screen.dart';
import 'package:go_router/go_router.dart';

/// Screen shown while waiting for driver approval (60 seconds timeout)
class WaitingApprovalScreen extends ConsumerStatefulWidget {
  final String tripId;
  final String driverName;

  const WaitingApprovalScreen({
    super.key,
    required this.tripId,
    required this.driverName,
  });

  @override
  ConsumerState<WaitingApprovalScreen> createState() =>
      _WaitingApprovalScreenState();
}

class _WaitingApprovalScreenState extends ConsumerState<WaitingApprovalScreen>
    with SingleTickerProviderStateMixin {
  late Timer _timer;
  int _remainingSeconds = 60;
  late AnimationController _animationController;
  bool _isDisposed = false;
  bool _hasNavigated = false; // حارس لمنع التنقل المتعدد

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _startTimer();

    // تسجيل الرحلة المعلقة مع AppLifecycleHandler
    appLifecycleHandler?.setPendingTrip(widget.tripId);
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
        _handleTimeout();
      }
    });
  }

  void _handleTimeout() {
    if (mounted) {
      ref.read(tripControllerProvider.notifier).cancelTripById(widget.tripId);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('انتهت مهلة انتظار السائق. يرجى اختيار سائق آخر'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  /// Show cancel confirmation and handle result
  void _showCancelDialog() {
    showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء الطلب؟'),
        content: const Text('هل أنت متأكد من إلغاء طلب السطحة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('نعم، ألغِ'),
          ),
        ],
      ),
    ).then((shouldCancel) {
      if (shouldCancel == true && mounted) {
        _cancelTrip();
      }
    });
  }

  Future<void> _cancelTrip() async {
    _timer.cancel();
    await ref
        .read(tripControllerProvider.notifier)
        .cancelTripById(widget.tripId);
    if (mounted) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        context.go('/customer');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إلغاء الطلب'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _timer.cancel();
    _animationController.dispose();
    // مسح الرحلة المعلقة عند الخروج من الشاشة بشكل طبيعي
    appLifecycleHandler?.clearPendingTrip();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ❌ تم حذف ref.watch - كان يسبب إعادة بناء متكررة تؤدي للاهتزاز
    // ✅ ref.listen كافي لمراقبة تغييرات الحالة

    // Listen for trip status changes
    ref.listen(tripControllerProvider, (prev, next) {
      if (_hasNavigated) return; // منع التنقل المتعدد
      if (next.activeTrip == null) return;

      final status = next.tripStatus;

      if (status == TripStatus.accepted) {
        _hasNavigated = true; // تعيين الحارس قبل التنقل
        _timer.cancel();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentScreen(
              tripId: next.activeTrip!['id'],
              price: (next.activeTrip!['price'] as num).toDouble(),
            ),
          ),
        );
      }

      if (status == TripStatus.rejected) {
        _hasNavigated = true; // تعيين الحارس قبل التنقل
        _timer.cancel();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('عذراً، رفض السائق الطلب. يرجى اختيار سائق آخر'),
            backgroundColor: Colors.red,
          ),
        );
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // تأخير عرض النافذة المنبثقة لمنع تعارض أوامر الانتقال وتخريب الشاشة (Grey Screen)
        Future.microtask(() => _showCancelDialog());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _showCancelDialog,
          ),
          title: const Text('طلب مُرسل'),
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Circular progress around avatar
                  SizedBox(
                    width: 180,
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer glow ring
                        SizedBox(
                          width: 180,
                          height: 180,
                          child: CircularProgressIndicator(
                            value: _remainingSeconds / 60,
                            strokeWidth: 5,
                            backgroundColor: AppTheme.cardBorder,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _remainingSeconds > 20
                                  ? AppTheme.primaryBlue
                                  : _remainingSeconds > 10
                                  ? AppTheme.warningAmber
                                  : AppTheme.errorRed,
                            ),
                          ),
                        ),
                        // Avatar circle
                        CircleAvatar(
                          radius: 65,
                          backgroundColor: AppTheme.cardBg,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.local_shipping,
                                size: 40,
                                color: AppTheme.primaryBlue,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.driverName,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Waiting status chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: AppTheme.radiusXL,
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'في انتظار موافقة السائق...',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Large Timer
                  Text(
                    '00:${_remainingSeconds.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                      letterSpacing: 4,
                    ),
                  ),
                  Text(
                    'الوقت المتبقي',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),

                  const SizedBox(height: 32),

                  // Warning card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: AppTheme.radiusMedium,
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.infoBlue.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.info_outline,
                            color: AppTheme.infoBlue,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'لا تغلق التطبيق',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'طلبك قيد المراجعة. إغلاق التطبيق قد يلغي الطلب.',
                                style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Cancel button
                  TextButton(
                    onPressed: _showCancelDialog,
                    child: Text(
                      'إلغاء الطلب',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Payment Screen with 10-minute countdown
/// Fixed: Uses Timer instead of AnimationController to prevent excessive rebuilds
/// Supports wallet balance for payment
class PaymentScreen extends ConsumerStatefulWidget {
  final String tripId;
  final double price;

  const PaymentScreen({super.key, required this.tripId, required this.price});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  // استخدام Timer عادي بدلاً من AnimationController لتجنب الاهتزاز
  Timer? _countdownTimer;

  static const int _totalSeconds = 10 * 60; // 10 minutes
  int _remainingSeconds = _totalSeconds;

  bool _isProcessing = false;
  bool _isCancelling = false;
  bool _tripCancelledByOther = false;
  bool _useWallet = true;

  double _walletBalance = 0;

  @override
  void initState() {
    super.initState();
    _loadWalletBalance();

    // بدء مراقبة الرحلة وحساب الوقت المتبقي من payment_deadline
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref
          .read(tripControllerProvider.notifier)
          .startTripStream(widget.tripId);
      _calculateRemainingFromDeadline();
      _startCountdown();
    });
  }

  /// حساب الوقت المتبقي من payment_deadline المخزن في قاعدة البيانات
  void _calculateRemainingFromDeadline() {
    final tripState = ref.read(tripControllerProvider);
    final trip = tripState.activeTrip;
    if (trip != null && trip['payment_deadline'] != null) {
      final deadline = DateTime.tryParse(trip['payment_deadline']);
      if (deadline != null) {
        final deadlineUtc = deadline.isUtc ? deadline : deadline.toUtc();
        final remaining = deadlineUtc
            .difference(DateTime.now().toUtc())
            .inSeconds;
        setState(() {
          _remainingSeconds = remaining > 0 ? remaining : 0;
        });
        if (remaining <= 0) {
          _handleTimeout();
          return;
        }
      }
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        timer.cancel();
        _handleTimeout();
      }
    });
  }

  Future<void> _loadWalletBalance() async {
    await ref.read(walletControllerProvider.notifier).loadBalance();
    if (mounted) {
      final balance = ref.read(walletControllerProvider).balance;
      setState(() {
        _walletBalance = balance;
      });
    }
  }

  void _handleTimeout() {
    _countdownTimer?.cancel();
    ref
        .read(tripControllerProvider.notifier)
        .updateToStatus(TripStatus.paymentTimeout);
    if (mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('انتهت مهلة الدفع. تم إلغاء الرحلة'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// حساب المبالغ
  double get _walletUsage => _useWallet
      ? (_walletBalance >= widget.price ? widget.price : _walletBalance)
      : 0;

  double get _remainingToPay => widget.price - _walletUsage;

  /// التحقق من حالة الرحلة قبل الدفع
  Future<bool> _checkTripStatus() async {
    final tripState = ref.read(tripControllerProvider);
    if (tripState.activeTrip == null) return false;

    final status = tripState.tripStatus;
    if (status != TripStatus.accepted) {
      return false;
    }
    return true;
  }

  Future<void> _processPayment() async {
    setState(() => _isProcessing = true);

    // التحقق من حالة الرحلة قبل الدفع
    final isValidStatus = await _checkTripStatus();
    if (!isValidStatus) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('عذراً، تم إلغاء الرحلة من قِبل السائق'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.popUntil(context, (route) => route.isFirst);
      }
      return;
    }

    // خصم من المحفظة إذا كان مفعلاً
    if (_useWallet && _walletUsage > 0) {
      await ref
          .read(walletControllerProvider.notifier)
          .deductBalance(
            _walletUsage,
            tripId: widget.tripId,
            description: 'دفع رحلة',
          );
    }

    // محاكاة الدفع (للمبلغ المتبقي)
    await Future.delayed(const Duration(seconds: 2));

    await ref
        .read(tripControllerProvider.notifier)
        .updateToStatus(TripStatus.paid);

    if (mounted) {
      _countdownTimer?.cancel();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerTripTrackingScreen(tripId: widget.tripId),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم الدفع بنجاح! السائق سيبدأ الرحلة قريباً'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  /// إلغاء الرحلة من قِبل العميل
  Future<void> _cancelTrip() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء الرحلة؟'),
        content: const Text('هل أنت متأكد من إلغاء الرحلة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('نعم، ألغِ'),
          ),
        ],
      ),
    );

    if (shouldCancel == true && mounted) {
      setState(() => _isCancelling = true);
      _countdownTimer?.cancel();

      await ref
          .read(tripControllerProvider.notifier)
          .cancelTripById(widget.tripId);

      // إعادة تحميل رصيد المحفظة بعد الإلغاء (لعرض المبلغ المسترد)
      await ref.read(walletControllerProvider.notifier).loadBalance();

      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إلغاء الرحلة وإرجاع المبلغ للمحفظة'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<bool> _onWillPop() async {
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('مغادرة صفحة الدفع؟'),
        content: Text(
          'لديك ${_formatTime(_remainingSeconds)} لإتمام الدفع.\n'
          'يمكنك الدفع لاحقاً من قسم التتبع.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('البقاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('مغادرة'),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Color _getTimerColor() {
    if (_remainingSeconds < 60) return Colors.red;
    if (_remainingSeconds < 120) return Colors.orange;
    return Colors.orange;
  }

  void _handleDriverCancellation() {
    if (_tripCancelledByOther) return;
    _tripCancelledByOther = true;
    _countdownTimer?.cancel();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('عذراً، تم إلغاء الرحلة من قِبل السائق'),
          backgroundColor: Colors.red,
        ),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // مراقبة حالة الرحلة فقط للإلغاء - بدون ref.watch لتجنب الاهتزاز
    ref.listen(tripControllerProvider, (prev, next) {
      if (next.activeTrip == null) return;
      final status = next.tripStatus;
      if (status == TripStatus.cancelledByDriver) {
        _handleDriverCancellation();
      }
    });

    // مراقبة رصيد المحفظة - تحديث دائماً عند تغير الرصيد
    ref.listen(walletControllerProvider, (prev, next) {
      if (next.balance != _walletBalance) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _walletBalance = next.balance;
            });
          }
        });
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الدفع'),
          automaticallyImplyLeading: false,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Timer Card
              _buildTimerCard(),

              const SizedBox(height: 24),

              // Price Card
              _buildPriceCard(),

              const SizedBox(height: 24),

              // Wallet Section
              if (_walletBalance > 0) ...[
                _buildWalletSection(),
                const SizedBox(height: 24),
              ],

              // Payment Summary
              _buildPaymentSummary(),

              const SizedBox(height: 24),

              // Payment Methods
              const Text(
                'طريقة الدفع',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),

              _PaymentMethodTile(
                icon: Icons.credit_card,
                title: 'الدفع الإلكتروني',
                subtitle: _remainingToPay > 0
                    ? '${_remainingToPay.toStringAsFixed(0)} درهم'
                    : 'مغطى بالكامل من المحفظة',
                isSelected: true,
                onTap: () {},
              ),

              const SizedBox(height: 32),

              // Pay Button
              ElevatedButton(
                onPressed: _isProcessing || _isCancelling
                    ? null
                    : _processPayment,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppTheme.successGreen,
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _remainingToPay > 0
                            ? 'ادفع ${_remainingToPay.toStringAsFixed(0)} درهم'
                            : 'تأكيد الدفع من المحفظة',
                        style: const TextStyle(fontSize: 18),
                      ),
              ),

              const SizedBox(height: 16),

              // Cancel Button
              OutlinedButton.icon(
                onPressed: _isProcessing || _isCancelling ? null : _cancelTrip,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                icon: _isCancelling
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.red,
                        ),
                      )
                    : const Icon(Icons.cancel),
                label: Text(_isCancelling ? 'جارِ الإلغاء...' : 'إلغاء الرحلة'),
              ),

              const SizedBox(height: 12),

              TextButton(
                onPressed: _isProcessing || _isCancelling
                    ? null
                    : () async {
                        final shouldLeave = await _onWillPop();
                        if (shouldLeave && context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                child: const Text('الدفع لاحقاً من قسم التتبع'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimerCard() {
    final color = _getTimerColor();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.timer, size: 48, color: color),
          const SizedBox(height: 8),
          Text(
            _formatTime(_remainingSeconds),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'الوقت المتبقي للدفع',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          Text(
            'المبلغ الإجمالي',
            style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.price.toStringAsFixed(0)} درهم',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.successGreen.withValues(alpha: 0.08),
        borderRadius: AppTheme.radiusMedium,
        border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet, color: Colors.green[700]),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'رصيد المحفظة',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${_walletBalance.toStringAsFixed(0)} درهم',
                      style: TextStyle(
                        color: Colors.green[700],
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _useWallet,
                onChanged: (value) {
                  setState(() {
                    _useWallet = value;
                  });
                },
                activeTrackColor: Colors.green.withValues(alpha: 0.5),
                thumbColor: WidgetStateProperty.all(Colors.green),
              ),
            ],
          ),
          if (_useWallet && _walletUsage > 0) ...[
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('سيتم استخدام'),
                Text(
                  '${_walletUsage.toStringAsFixed(0)} درهم',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المبلغ الإجمالي'),
              Text('${widget.price.toStringAsFixed(0)} درهم'),
            ],
          ),
          if (_useWallet && _walletUsage > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('من المحفظة', style: TextStyle(color: Colors.green)),
                Text(
                  '- ${_walletUsage.toStringAsFixed(0)} درهم',
                  style: const TextStyle(color: Colors.green),
                ),
              ],
            ),
          ],
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'المبلغ المتبقي',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                '${_remainingToPay.toStringAsFixed(0)} درهم',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Payment Method Tile Widget
class _PaymentMethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final bool isDisabled;
  final VoidCallback onTap;

  const _PaymentMethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    // ignore: unused_element_parameter
    this.isDisabled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDisabled ? AppTheme.darkBg : AppTheme.cardBg,
          borderRadius: AppTheme.radiusMedium,
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.cardBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isDisabled ? AppTheme.textMuted : AppTheme.primaryBlue,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDisabled
                          ? AppTheme.textMuted
                          : AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppTheme.primaryBlue),
          ],
        ),
      ),
    );
  }
}
