import 'package:flutter_test/flutter_test.dart';
import 'package:satthaapp3/core/enums/trip_status.dart';

void main() {
  group('TripStatus', () {
    group('fromString', () {
      test('converts all valid database strings', () {
        expect(TripStatus.fromString('pending'), TripStatus.pending);
        expect(TripStatus.fromString('rejected'), TripStatus.rejected);
        expect(
          TripStatus.fromString('cancelled_by_customer'),
          TripStatus.cancelledByCustomer,
        );
        expect(
          TripStatus.fromString('cancelled_by_driver'),
          TripStatus.cancelledByDriver,
        );
        expect(TripStatus.fromString('accepted'), TripStatus.accepted);
        expect(
          TripStatus.fromString('payment_timeout'),
          TripStatus.paymentTimeout,
        );
        expect(TripStatus.fromString('paid'), TripStatus.paid);
        expect(
          TripStatus.fromString('en_route_pickup'),
          TripStatus.enRoutePickup,
        );
        expect(
          TripStatus.fromString('arrived_pickup'),
          TripStatus.arrivedPickup,
        );
        expect(TripStatus.fromString('lifted'), TripStatus.lifted);
        expect(
          TripStatus.fromString('lifted_confirmed'),
          TripStatus.liftedConfirmed,
        );
        expect(
          TripStatus.fromString('en_route_dropoff'),
          TripStatus.enRouteDropoff,
        );
        expect(
          TripStatus.fromString('arrived_dropoff'),
          TripStatus.arrivedDropoff,
        );
        expect(
          TripStatus.fromString('vehicle_dropped'),
          TripStatus.vehicleDropped,
        );
        expect(TripStatus.fromString('completed'), TripStatus.completed);
      });

      test('returns pending for unknown status', () {
        expect(TripStatus.fromString('unknown'), TripStatus.pending);
        expect(TripStatus.fromString(''), TripStatus.pending);
      });
    });

    group('toDbString', () {
      test('converts all enum values to database strings', () {
        expect(TripStatus.pending.toDbString(), 'pending');
        expect(TripStatus.rejected.toDbString(), 'rejected');
        expect(
          TripStatus.cancelledByCustomer.toDbString(),
          'cancelled_by_customer',
        );
        expect(
          TripStatus.cancelledByDriver.toDbString(),
          'cancelled_by_driver',
        );
        expect(TripStatus.accepted.toDbString(), 'accepted');
        expect(TripStatus.paymentTimeout.toDbString(), 'payment_timeout');
        expect(TripStatus.paid.toDbString(), 'paid');
        expect(TripStatus.enRoutePickup.toDbString(), 'en_route_pickup');
        expect(TripStatus.arrivedPickup.toDbString(), 'arrived_pickup');
        expect(TripStatus.lifted.toDbString(), 'lifted');
        expect(TripStatus.liftedConfirmed.toDbString(), 'lifted_confirmed');
        expect(TripStatus.enRouteDropoff.toDbString(), 'en_route_dropoff');
        expect(TripStatus.arrivedDropoff.toDbString(), 'arrived_dropoff');
        expect(TripStatus.vehicleDropped.toDbString(), 'vehicle_dropped');
        expect(TripStatus.completed.toDbString(), 'completed');
      });

      test('roundtrip fromString -> toDbString preserves value', () {
        for (final status in TripStatus.values) {
          final dbString = status.toDbString();
          final roundtrip = TripStatus.fromString(dbString);
          expect(roundtrip, status);
        }
      });
    });

    group('arabicName', () {
      test('all statuses have non-empty Arabic names', () {
        for (final status in TripStatus.values) {
          expect(status.arabicName, isNotEmpty);
        }
      });
    });

    group('isOngoing', () {
      test('returns true for active states', () {
        expect(TripStatus.paid.isOngoing, isTrue);
        expect(TripStatus.enRoutePickup.isOngoing, isTrue);
        expect(TripStatus.arrivedPickup.isOngoing, isTrue);
        expect(TripStatus.lifted.isOngoing, isTrue);
        expect(TripStatus.liftedConfirmed.isOngoing, isTrue);
        expect(TripStatus.enRouteDropoff.isOngoing, isTrue);
        expect(TripStatus.arrivedDropoff.isOngoing, isTrue);
        expect(TripStatus.vehicleDropped.isOngoing, isTrue);
      });

      test('returns false for non-active states', () {
        expect(TripStatus.pending.isOngoing, isFalse);
        expect(TripStatus.accepted.isOngoing, isFalse);
        expect(TripStatus.rejected.isOngoing, isFalse);
        expect(TripStatus.completed.isOngoing, isFalse);
        expect(TripStatus.cancelledByCustomer.isOngoing, isFalse);
      });
    });

    group('isTerminal', () {
      test('returns true for terminal states', () {
        expect(TripStatus.rejected.isTerminal, isTrue);
        expect(TripStatus.cancelledByCustomer.isTerminal, isTrue);
        expect(TripStatus.cancelledByDriver.isTerminal, isTrue);
        expect(TripStatus.paymentTimeout.isTerminal, isTrue);
        expect(TripStatus.completed.isTerminal, isTrue);
      });

      test('returns false for non-terminal states', () {
        expect(TripStatus.pending.isTerminal, isFalse);
        expect(TripStatus.paid.isTerminal, isFalse);
        expect(TripStatus.enRoutePickup.isTerminal, isFalse);
        expect(TripStatus.liftedConfirmed.isTerminal, isFalse);
      });
    });

    group('canBeCancelled', () {
      test('returns true for cancellable states', () {
        expect(TripStatus.pending.canBeCancelled, isTrue);
        expect(TripStatus.accepted.canBeCancelled, isTrue);
        expect(TripStatus.paid.canBeCancelled, isTrue);
        expect(TripStatus.enRoutePickup.canBeCancelled, isTrue);
        expect(TripStatus.arrivedPickup.canBeCancelled, isTrue);
        expect(TripStatus.lifted.canBeCancelled, isTrue);
      });

      test('returns false for non-cancellable states', () {
        expect(TripStatus.liftedConfirmed.canBeCancelled, isFalse);
        expect(TripStatus.enRouteDropoff.canBeCancelled, isFalse);
        expect(TripStatus.arrivedDropoff.canBeCancelled, isFalse);
        expect(TripStatus.vehicleDropped.canBeCancelled, isFalse);
        expect(TripStatus.completed.canBeCancelled, isFalse);
      });
    });

    group('isPendingPayment', () {
      test('returns true only for accepted', () {
        expect(TripStatus.accepted.isPendingPayment, isTrue);
        expect(TripStatus.pending.isPendingPayment, isFalse);
        expect(TripStatus.paid.isPendingPayment, isFalse);
      });
    });

    group('wasPaid', () {
      test('returns true for paid and ongoing states', () {
        expect(TripStatus.paid.wasPaid, isTrue);
        expect(TripStatus.enRoutePickup.wasPaid, isTrue);
        expect(TripStatus.arrivedPickup.wasPaid, isTrue);
      });

      test('returns false for terminal and pre-paid states', () {
        expect(TripStatus.pending.wasPaid, isFalse);
        expect(TripStatus.accepted.wasPaid, isFalse);
        expect(TripStatus.completed.wasPaid, isFalse);
        expect(TripStatus.rejected.wasPaid, isFalse);
      });
    });
  });
}
