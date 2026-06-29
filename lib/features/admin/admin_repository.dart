import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminRepository {
  final SupabaseClient _client;

  AdminRepository(this._client);

  /// Get dashboard statistics
  Future<Map<String, dynamic>> getDashboardStats() async {
    final stats = {
      'total_users': 0,
      'total_drivers': 0,
      'active_trips': 0,
      'completed_trips': 0,
      'total_revenue': 0.0,
      'pending_withdrawals': 0,
      'pending_tickets': 0,
    };

    try {
      // 1. Users count
      final customersRes = await _client
          .from('profiles')
          .select('id')
          .eq('role', 'customer')
          .count();
      stats['total_users'] = customersRes.count;

      // 2. Drivers count
      final driversRes = await _client
          .from('profiles')
          .select('id')
          .eq('role', 'driver')
          .count();
      stats['total_drivers'] = driversRes.count;

      // 3. Active Trips count
      final activeTripsRes = await _client
          .from('trips')
          .select('id')
          .inFilter('status', [
            'pending',
            'accepted',
            'en_route_pickup',
            'arrived_pickup',
            'lifted',
            'lifted_confirmed',
            'en_route_dropoff',
            'arrived_dropoff',
            'vehicle_dropped',
          ])
          .count();
      stats['active_trips'] = activeTripsRes.count;

      // 4. Completed Trips count
      final completedTripsRes = await _client
          .from('trips')
          .select('id')
          .eq('status', 'completed')
          .count();
      stats['completed_trips'] = completedTripsRes.count;

      // 5. Total Revenue (Sum from DB directly or fetch only prices)
      final revenueRes = await _client
          .from('trips')
          .select('price')
          .eq('status', 'completed');
      
      double revenue = 0;
      for (var trip in revenueRes) {
        revenue += ((trip['price'] as num?)?.toDouble() ?? 0.0);
      }
      stats['total_revenue'] = revenue;

      // 6. Pending Withdrawals
      final withdrawals = await _client
          .from('withdrawal_requests')
          .select('id')
          .eq('status', 'pending');
      stats['pending_withdrawals'] = withdrawals.length;

      // 4. Pending Support Tickets
      final tickets = await _client
          .from('support_tickets')
          .select('id')
          .eq('status', 'open');
      stats['pending_tickets'] = tickets.length;
    } catch (e) {
      debugPrint('Error fetching admin stats: $e');
    }

    return stats;
  }

  /// Get all users with their stats
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final response = await _client
        .from('profiles')
        .select('*')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Get all trips with details
  Future<List<Map<String, dynamic>>> getAllTrips() async {
    final response = await _client
        .from('trips')
        .select('*, customer:customer_id(*), driver:driver_id(*)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Delete a user (needs to be done carefully due to foreign keys)
  /// In this app, we might just ban them or delete their profile if allowed.
  Future<void> deleteUser(String userId) async {
    // Note: Due to foreign keys (trips, tickets) this might fail if they have records.
    // A better approach is to add an 'is_banned' column, but for now we try to delete profile.
    await _client.from('profiles').delete().eq('id', userId);
  }

  /// Get pending withdrawal requests
  Future<List<Map<String, dynamic>>> getWithdrawalRequests() async {
    final response = await _client
        .from('withdrawal_requests')
        .select('*, user:user_id(*)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Approve or Reject a withdrawal request
  Future<void> updateWithdrawalStatus(
    String id,
    String status, {
    String note = '',
  }) async {
    await _client
        .from('withdrawal_requests')
        .update({
          'status': status,
          'admin_note': note,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id);
  }
}
