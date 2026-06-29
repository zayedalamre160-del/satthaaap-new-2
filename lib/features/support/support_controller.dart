import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../auth/auth_controller.dart';
import 'support_repository.dart';

class SupportController
    extends Notifier<AsyncValue<List<Map<String, dynamic>>>> {
  late final SupportRepository _repository;

  String? get _userId {
    final authState = ref.read(authControllerProvider);
    // Supposing profile setup sets id, but actually we can check _repository or user.
    // Auth repository user might be easier. But auth tree provides profile map:
    // AuthRepository is inside AuthController
    // Wait, let's use supabase directly or auth_controller profile.
    // In this codebase profile has no id? Wait, Supabase.instance.client.auth.currentUser?.id
    // It's safer to read authControllerProvider.
    if (authState.profile != null) {
      return authState.profile!['id'];
    }
    return null;
  }

  @override
  AsyncValue<List<Map<String, dynamic>>> build() {
    _repository = ref.watch(supportRepositoryProvider);

    // We should delay state modification or just trigger loadTickets without await if safe
    Future.microtask(() => loadTickets());

    return const AsyncValue.loading();
  }

  Future<void> loadTickets() async {
    final userId = _userId;
    if (userId == null) {
      state = const AsyncValue.data([]);
      return;
    }

    try {
      state = const AsyncValue.loading();
      final tickets = await _repository.getUserTickets(userId);
      state = AsyncValue.data(tickets);
    } catch (e, st) {
      debugPrint('Error loading tickets: $e');
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> submitTicket({
    required String userType,
    required String issueType,
    required String description,
    String? tripId,
  }) async {
    final userId = _userId;
    if (userId == null) return;

    try {
      await _repository.createTicket(
        userId: userId,
        userType: userType,
        issueType: issueType,
        description: description,
        tripId: tripId,
      );
      await loadTickets();
    } catch (e) {
      debugPrint('Error submitting ticket: $e');
      rethrow;
    }
  }
}

final supportControllerProvider =
    NotifierProvider<SupportController, AsyncValue<List<Map<String, dynamic>>>>(
      () {
        return SupportController();
      },
    );
