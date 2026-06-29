import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/enums/enums.dart';
import '../../core/services/fcm_sender.dart';
import 'trip_repository.dart';
import '../wallet/wallet_repository.dart';

/// Provider for TripRepository
final tripRepositoryProvider = Provider<TripRepository>((ref) {
  return TripRepository(Supabase.instance.client);
});

/// Trip State
class TripState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic>? activeTrip;
  final List<Map<String, dynamic>> nearbyDrivers;

  TripState({
    this.isLoading = false,
    this.error,
    this.activeTrip,
    this.nearbyDrivers = const [],
  });

  TripState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? activeTrip,
    List<Map<String, dynamic>>? nearbyDrivers,
    bool clearActiveTrip = false,
  }) {
    return TripState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      activeTrip: clearActiveTrip ? null : (activeTrip ?? this.activeTrip),
      nearbyDrivers: nearbyDrivers ?? this.nearbyDrivers,
    );
  }

  TripStatus? get tripStatus {
    if (activeTrip == null) return null;
    return TripStatus.fromString(activeTrip!['status']);
  }
}

/// Trip Controller
class TripController extends Notifier<TripState> {
  late final TripRepository _repo;
  StreamSubscription? _tripSubscription;

  @override
  TripState build() {
    _repo = ref.read(tripRepositoryProvider);
    // تسجيل إلغاء الاشتراك عند إعادة بناء أو إلغاء المتحكم
    ref.onDispose(() {
      _tripSubscription?.cancel();
    });
    _checkActiveTrip();
    return TripState();
  }

  /// Check for existing active trip on app start
  Future<void> _checkActiveTrip() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    state = state.copyWith(isLoading: true);
    try {
      final trip = await _repo.getActiveTrip(userId);
      if (trip != null) {
        state = state.copyWith(isLoading: false, activeTrip: trip);
        _listenToTrip(trip['id']);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Search for nearby drivers
  Future<void> searchDrivers({String? carType}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final drivers = await _repo.getNearbyDrivers(carType: carType);
      state = state.copyWith(isLoading: false, nearbyDrivers: drivers);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Request a ride from a specific driver
  Future<void> requestRide({
    required LatLng pickup,
    required LatLng dropoff,
    required String driverId,
    required String carType,
    required double price,
    String? customerVehiclePlate,
    String? customerVehicleModel,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final customerId = Supabase.instance.client.auth.currentUser!.id;
      final trip = await _repo.createTrip(
        customerId: customerId,
        driverId: driverId,
        pickup: pickup,
        dropoff: dropoff,
        carType: carType,
        price: price,
        customerVehiclePlate: customerVehiclePlate,
        customerVehicleModel: customerVehicleModel,
      );

      if (trip != null) {
        state = state.copyWith(isLoading: false, activeTrip: trip);
        _listenToTrip(trip['id']);

        // إرسال الإشعار في الخلفية (بدون انتظار) لتسريع الانتقال للشاشة التالية
        _sendDriverNotification(driverId, carType, trip['id'].toString());
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// إرسال إشعار للسائق في الخلفية
  void _sendDriverNotification(String driverId, String carType, String tripId) {
    Supabase.instance.client
        .from('profiles')
        .select('fcm_token')
        .eq('id', driverId)
        .maybeSingle()
        .then((driverProfile) {
          if (driverProfile != null && driverProfile['fcm_token'] != null) {
            String token = driverProfile['fcm_token'] as String;
            FcmSender.sendPushNotification(
              fcmToken: token,
              title: 'طلب سطحة جديد! 🚨',
              body:
                  'يوجد عميل قيد الانتظار لخدمة $carType، افتح التطبيق للقبول!',
              data: {'tripId': tripId},
            );
          }
        })
        .catchError((e) {
          debugPrint('خطأ في إرسال الإشعار للسائق: $e');
        });
  }

  /// Listen to trip updates
  void _listenToTrip(String tripId) {
    _tripSubscription?.cancel();
    _tripSubscription = _repo.streamTrip(tripId).listen((data) {
      if (data.isNotEmpty) {
        final newTrip = data.first;
        final currentTrip = state.activeTrip;

        // تجنب التحديثات غير الضرورية - فقط تحديث إذا تغيرت البيانات
        final hasChanged =
            currentTrip == null ||
            currentTrip['status'] != newTrip['status'] ||
            currentTrip['updated_at'] != newTrip['updated_at'];

        if (hasChanged) {
          state = state.copyWith(activeTrip: newTrip);
        }
      }
    });
  }

  /// Start streaming a specific trip (public method for screens)
  Future<void> startTripStream(String tripId) async {
    // First get the trip data
    final trip = await _repo.getTrip(tripId);
    if (trip != null) {
      state = state.copyWith(activeTrip: trip);
      _listenToTrip(tripId);
    }
  }

  /// Cancel trip (by customer) - uses activeTrip
  Future<void> cancelTrip() async {
    debugPrint(
      '❌ TripController: cancelTrip called, activeTrip: ${state.activeTrip}',
    );
    if (state.activeTrip == null) {
      debugPrint('❌ TripController: No active trip to cancel');
      return;
    }
    await cancelTripById(state.activeTrip!['id']);
  }

  /// Cancel trip by ID (by customer)
  /// يقوم بإرجاع المبلغ للمحفظة فقط إذا كانت الرحلة مدفوعة فعلاً
  /// يقوم بإعادة السائق للحالة المتصلة دائماً
  Future<void> cancelTripById(String tripId) async {
    debugPrint('❌ TripController: cancelTripById called for tripId: $tripId');

    String? driverId;

    try {
      // التحقق من حالة الرحلة قبل الإلغاء
      final trip = await _repo.getTrip(tripId);

      if (trip != null) {
        final status = TripStatus.fromString(trip['status']);
        final price = (trip['price'] as num?)?.toDouble() ?? 0;
        final customerId = trip['customer_id'] as String?;
        driverId = trip['driver_id'] as String?;

        debugPrint(
          '❌ TripController: Trip status=$status, driverId=$driverId, price=$price, wasPaid=${status.wasPaid}',
        );

        // إرجاع المبلغ للمحفظة فقط إذا تم الدفع فعلاً (حالة paid أو أعلى)
        if (status.wasPaid && price > 0 && customerId != null) {
          try {
            final walletRepo = WalletRepository();
            await walletRepo.refundTrip(customerId, price, tripId);
            debugPrint('💰 TripController: Refunded $price to customer wallet');
          } catch (refundError) {
            debugPrint('⚠️ TripController: Refund failed: $refundError');
          }
        } else {
          debugPrint(
            'ℹ️ TripController: No refund needed (status=$status, wasPaid=${status.wasPaid})',
          );
        }
      }

      // تحديث حالة الرحلة
      await _repo.updateTripStatus(tripId, TripStatus.cancelledByCustomer);
      debugPrint('❌ TripController: Trip cancelled successfully');
    } catch (e) {
      debugPrint('❌ TripController: Error during cancellation: $e');
    }

    // إعادة السائق للحالة المتصلة - يجب أن تتم دائماً حتى لو فشلت خطوة سابقة
    if (driverId != null) {
      try {
        await _repo.setDriverOnlineStatus(driverId, true);
        debugPrint(
          '🟢 TripController: Driver $driverId set back to online after customer cancellation',
        );
      } catch (driverError) {
        debugPrint(
          '⚠️ TripController: Failed to set driver online: $driverError',
        );
      }
    }

    _tripSubscription?.cancel();
    state = state.copyWith(clearActiveTrip: true);
  }

  /// تحديث موقع السائق الحي على الخريطة
  Future<void> updateDriverLocation(
    double lat,
    double lng,
    double heading,
  ) async {
    final trip = state.activeTrip;
    if (trip == null) return;

    final tripId = trip['id'] as String;
    final driverId = Supabase.instance.client.auth.currentUser?.id;

    if (driverId == null) return;

    // تحديث الحالة المحلية فوراً (بدون انتظار الشبكة) لحركة سلسة
    final updatedTrip = Map<String, dynamic>.from(trip);
    updatedTrip['driver_current_lat'] = lat;
    updatedTrip['driver_current_lng'] = lng;
    updatedTrip['driver_heading'] = heading;
    state = state.copyWith(activeTrip: updatedTrip);

    // إرسال للقاعدة في الخلفية
    _repo
        .updateDriverLiveLocation(
          tripId: tripId,
          driverId: driverId,
          lat: lat,
          lng: lng,
          heading: heading,
        )
        .catchError((e) {
          debugPrint('خطأ في تحديث الموقع: $e');
        });
  }

  /// Accept trip (by driver)
  Future<void> acceptTrip(String tripId) async {
    final trip = await _repo.getTrip(tripId);
    if (trip != null && trip['status'] == 'pending') {
      try {
        // تخزين موعد انتهاء الدفع (10 دقائق من الآن) مع تحديث الحالة
        final paymentDeadline = DateTime.now().add(const Duration(minutes: 10));
        await _repo.updateTripWithPaymentDeadline(
          tripId,
          TripStatus.accepted,
          paymentDeadline,
        );

        // بدء الاستماع فوراً لتسريع الانتقال
        _listenToTrip(tripId);

        // تحديث الحالة المحلية مباشرة (بدون انتظار طلب شبكي إضافي)
        final updatedTrip = Map<String, dynamic>.from(trip);
        updatedTrip['status'] = 'accepted';
        updatedTrip['payment_deadline'] = paymentDeadline.toIso8601String();
        state = state.copyWith(activeTrip: updatedTrip);

        // جعل السائق غير متصل - يجب الانتظار لضمان عدم ظهوره للعملاء
        final userId = Supabase.instance.client.auth.currentUser?.id;
        if (userId != null) {
          // محاولة 3 مرات لضمان إزالة السائق من قائمة المتاحين
          for (int i = 0; i < 3; i++) {
            try {
              await _repo.setDriverOnlineStatus(userId, false);
              debugPrint('🔴 TripController: Driver set offline successfully (attempt ${i + 1})');
              break;
            } catch (e) {
              debugPrint('⚠️ TripController: Failed to set driver offline (attempt ${i + 1}): $e');
              if (i < 2) await Future.delayed(const Duration(milliseconds: 500));
            }
          }
        }

        // تحديث البيانات الكاملة من الخادم في الخلفية
        _repo.getTrip(tripId).then((freshTrip) {
          if (freshTrip != null) {
            state = state.copyWith(activeTrip: freshTrip);
          }
        });
      } on PostgrestException catch (e) {
        if (e.message.contains('driver_name')) {
          throw '⚠️ خطأ برمجي في قاعدة البيانات!\nلقد قمت بإضافة (Trigger) في Supabase للإشعارات يطلب حقل "driver_name" غير الموجود.\nيرجى فتح رابط Supabase الخاص بك ثم الذهاب لـ SQL Editor وتشغيل الكود الموجود في مجلد التطبيق (database/fix_driver_name_error.sql) لحل المشكلة فوراً.';
        }
        rethrow;
      }
    } else {
      throw 'هذا الطلب لم يعد متاحاً';
    }
  }

  /// Reject trip (by driver)
  Future<void> rejectTrip(String tripId) async {
    await _repo.updateTripStatus(tripId, TripStatus.rejected);
  }

  /// Cancel trip by driver
  /// يقوم بإرجاع المبلغ للمحفظة فقط إذا كانت الرحلة مدفوعة فعلاً
  Future<void> cancelTripByDriver(String tripId) async {
    debugPrint(
      '❌ TripController: cancelTripByDriver called for tripId: $tripId',
    );

    try {
      // التحقق من حالة الرحلة قبل الإلغاء
      final trip = await _repo.getTrip(tripId);

      if (trip != null) {
        final status = TripStatus.fromString(trip['status']);
        final price = (trip['price'] as num?)?.toDouble() ?? 0;
        final customerId = trip['customer_id'] as String?;

        debugPrint(
          '❌ TripController: Trip status=$status, price=$price, wasPaid=${status.wasPaid}',
        );

        // إرجاع المبلغ للمحفظة فقط إذا تم الدفع فعلاً
        if (status.wasPaid && price > 0 && customerId != null) {
          try {
            final walletRepo = WalletRepository();
            await walletRepo.refundTrip(customerId, price, tripId);
            debugPrint(
              '💰 TripController: Refunded $price to customer wallet (driver cancelled)',
            );
          } catch (refundError) {
            debugPrint('⚠️ TripController: Refund failed: $refundError');
          }
        }
      }

      // تحديث حالة الرحلة
      await _repo.updateTripStatus(tripId, TripStatus.cancelledByDriver);
      debugPrint('❌ TripController: Trip cancelled by driver successfully');
    } catch (e) {
      debugPrint('❌ TripController: Error during driver cancellation: $e');
    }

    // إعادة السائق للحالة المتصلة - يجب أن تتم دائماً
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      try {
        await _repo.setDriverOnlineStatus(userId, true);
        debugPrint(
          '🟢 TripController: Driver set back to online after cancellation',
        );
      } catch (driverError) {
        debugPrint(
          '⚠️ TripController: Failed to set driver online: $driverError',
        );
      }
    }

    _tripSubscription?.cancel();
    state = state.copyWith(clearActiveTrip: true);
  }

  /// Update trip to next status (driver actions)
  Future<void> updateToStatus(TripStatus status) async {
    if (state.activeTrip == null) return;

    // Optimistically update the UI to instantly reflect the new status
    final updatedTrip = Map<String, dynamic>.from(state.activeTrip!);
    updatedTrip['status'] = status.toDbString();
    updatedTrip['updated_at'] = DateTime.now().toIso8601String();
    state = state.copyWith(activeTrip: updatedTrip);

    // Continue with backend updates in the background
    try {
      await _repo.updateTripStatus(state.activeTrip!['id'], status);

      // إذا اكتملت الرحلة أو انتهت مهلة الدفع، أعد السائق للحالة المتصلة
      if (status == TripStatus.completed ||
          status == TripStatus.paymentTimeout) {
        final driverId = state.activeTrip!['driver_id'] as String?;
        final userId = Supabase.instance.client.auth.currentUser?.id;
        final idToUse = driverId ?? userId;
        if (idToUse != null) {
          try {
            await _repo.setDriverOnlineStatus(idToUse, true);
            debugPrint(
              '🟢 TripController: Driver set back to online after $status',
            );
          } catch (e) {
            debugPrint(
              '⚠️ TripController: Failed to set driver online after $status: $e',
            );
          }
        }
      } else {
        // ضمان بقاء السائق غير متصل أثناء الملاحة (حزام وحمالات)
        final activeStatuses = [
          TripStatus.enRoutePickup,
          TripStatus.arrivedPickup,
          TripStatus.lifted,
          TripStatus.liftedConfirmed,
          TripStatus.enRouteDropoff,
          TripStatus.arrivedDropoff,
          TripStatus.vehicleDropped,
        ];
        if (activeStatuses.contains(status)) {
          final userId = Supabase.instance.client.auth.currentUser?.id;
          if (userId != null) {
            _repo.setDriverOnlineStatus(userId, false).catchError((e) {
              debugPrint('⚠️ Belt check: Failed to keep driver offline: $e');
            });
          }
        }
      }
    } on PostgrestException catch (e) {
      if (e.message.contains('driver_name')) {
        throw '⚠️ خطأ برمجي في قاعدة البيانات!\nلقد قمت بإضافة (Trigger) في Supabase للإشعارات يطلب حقل "driver_name" غير الموجود.\nيرجى فتح رابط Supabase الخاص بك ثم الذهاب لـ SQL Editor وتشغيل الكود الموجود في مجلد التطبيق (database/fix_driver_name_error.sql) لحل المشكلة فوراً.';
      }
      rethrow;
    }
  }

  void dispose() {
    _tripSubscription?.cancel();
  }
}

/// Trip Controller Provider
final tripControllerProvider = NotifierProvider<TripController, TripState>(() {
  return TripController();
});
