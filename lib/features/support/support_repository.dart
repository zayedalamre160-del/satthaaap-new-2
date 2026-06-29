import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supportRepositoryProvider = Provider((ref) => SupportRepository());

class SupportRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> createTicket({
    required String userId,
    required String userType,
    required String issueType,
    required String description,
    String? tripId,
  }) async {
    await _supabase.from('support_tickets').insert({
      'user_id': userId,
      'user_type': userType,
      'issue_type': issueType,
      'description': description,
      if (tripId != null) 'trip_id': tripId,
    });
  }

  Future<List<Map<String, dynamic>>> getUserTickets(String userId) async {
    final res = await _supabase
        .from('support_tickets')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }
}
