import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shimmer_loading.dart';

/// شاشة عرض تقييمات السائق المفصّلة
class DriverRatingsScreen extends StatefulWidget {
  final String driverId;
  final String driverName;

  const DriverRatingsScreen({
    super.key,
    required this.driverId,
    required this.driverName,
  });

  @override
  State<DriverRatingsScreen> createState() => _DriverRatingsScreenState();
}

class _DriverRatingsScreenState extends State<DriverRatingsScreen> {
  List<Map<String, dynamic>> _ratings = [];
  bool _isLoading = true;
  double _averageRating = 0;
  Map<int, int> _ratingDistribution = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

  @override
  void initState() {
    super.initState();
    _loadRatings();
  }

  Future<void> _loadRatings() async {
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('trips')
          .select(
            'customer_rating, customer_comment, customer_name, completed_at',
          )
          .eq('driver_id', widget.driverId)
          .not('customer_rating', 'is', null)
          .gt('customer_rating', 0)
          .order('completed_at', ascending: false)
          .limit(100);

      final trips = List<Map<String, dynamic>>.from(response);

      // حساب المتوسط والتوزيع
      double total = 0;
      final dist = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

      for (final trip in trips) {
        final r = (trip['customer_rating'] as num).toInt();
        total += r;
        dist[r] = (dist[r] ?? 0) + 1;
      }

      setState(() {
        _ratings = trips;
        _averageRating = trips.isEmpty ? 0 : total / trips.length;
        _ratingDistribution = dist;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading ratings: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('تقييمات ${widget.driverName}')),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: ShimmerList(itemCount: 4),
            )
          : _ratings.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.star_border, size: 64, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد تقييمات بعد',
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadRatings,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // بطاقة ملخص التقييم
                  _buildSummaryCard(),
                  const SizedBox(height: 24),

                  // عنوان التعليقات
                  Text(
                    'التعليقات (${_ratings.where((r) => r['customer_comment'] != null && r['customer_comment'].toString().isNotEmpty).length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // قائمة التقييمات
                  ..._ratings.map((r) => _buildRatingCard(r)),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            // المتوسط الكبير
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Text(
                    _averageRating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      return Icon(
                        i < _averageRating.round()
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 20,
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_ratings.length} تقييم',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 16),

            // توزيع النجوم
            Expanded(
              flex: 3,
              child: Column(
                children: [5, 4, 3, 2, 1].map((star) {
                  final count = _ratingDistribution[star] ?? 0;
                  final percentage = _ratings.isEmpty
                      ? 0.0
                      : count / _ratings.length;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Text('$star', style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        const Icon(Icons.star, size: 12, color: Colors.amber),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: percentage,
                              backgroundColor: AppTheme.primaryBlue.withValues(
                                alpha: 0.1,
                              ),
                              valueColor: const AlwaysStoppedAnimation(
                                Colors.amber,
                              ),
                              minHeight: 8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 24,
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingCard(Map<String, dynamic> rating) {
    final stars = (rating['customer_rating'] as num?)?.toInt() ?? 0;
    final comment = rating['customer_comment']?.toString() ?? '';
    final name = rating['customer_name'] ?? 'عميل';
    final completedAt = DateTime.tryParse(rating['completed_at'] ?? '');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // الاسم + النجوم + التاريخ
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.1),
                  child: Text(
                    name.isNotEmpty ? name[0] : '?',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Row(
                        children: [
                          ...List.generate(
                            5,
                            (i) => Icon(
                              i < stars ? Icons.star : Icons.star_border,
                              size: 14,
                              color: Colors.amber,
                            ),
                          ),
                          if (completedAt != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              _formatDate(completedAt),
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // التعليق
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(comment, style: const TextStyle(fontSize: 13, height: 1.4)),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
