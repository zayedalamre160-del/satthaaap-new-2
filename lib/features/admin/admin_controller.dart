import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(Supabase.instance.client);
});

// Providers for data streams or simple fetch
final adminStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getDashboardStats();
});

final allUsersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllUsers();
});

final allTripsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllTrips();
});

final withdrawalRequestsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getWithdrawalRequests();
});

// A provider to refire queries when needed (like a refresh trigger)
class AdminPanelNotifier extends Notifier<void> {
  @override
  void build() {}

  void refreshAll() {
    ref.invalidate(adminStatsProvider);
    ref.invalidate(allUsersProvider);
    ref.invalidate(allTripsProvider);
    ref.invalidate(withdrawalRequestsProvider);
  }

  Future<void> rejectWithdrawal(String id, String note) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.updateWithdrawalStatus(id, 'rejected', note: note);
    // Note: We should probably return the money to the user's wallet, but this depends on your business logic.
    // For now, let's just mark it rejected.
    ref.invalidate(withdrawalRequestsProvider);
  }

  Future<void> approveWithdrawal(String id) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.updateWithdrawalStatus(
      id,
      'approved',
      note: 'تم التحويل بنجاح.',
    );
    ref.invalidate(withdrawalRequestsProvider);
  }

  Future<void> deleteUser(String id) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.deleteUser(id);
    ref.invalidate(allUsersProvider);
  }
}

final adminPanelProvider = NotifierProvider<AdminPanelNotifier, void>(() {
  return AdminPanelNotifier();
});
