/// SupportTicket data model - type-safe representation of a support ticket.
class SupportTicket {
  final String id;
  final String userId;
  final String userType;
  final String issueType;
  final String description;
  final String? tripId;
  final String status;
  final DateTime createdAt;

  const SupportTicket({
    required this.id,
    required this.userId,
    required this.userType,
    required this.issueType,
    required this.description,
    this.tripId,
    this.status = 'open',
    required this.createdAt,
  });

  /// Create a SupportTicket from a JSON map (database row).
  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      userType: json['user_type'] as String,
      issueType: json['issue_type'] as String,
      description: json['description'] as String,
      tripId: json['trip_id'] as String?,
      status: json['status'] as String? ?? 'open',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Convert to JSON map for database operations.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'user_type': userType,
      'issue_type': issueType,
      'description': description,
      if (tripId != null) 'trip_id': tripId,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Localized status name.
  String get statusArabic {
    switch (status) {
      case 'open':
        return 'مفتوحة';
      case 'in_progress':
        return 'قيد المعالجة';
      case 'resolved':
        return 'تم الحل';
      case 'closed':
        return 'مغلقة';
      default:
        return status;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is SupportTicket && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'SupportTicket(id: $id, type: $issueType, status: $status)';
}
