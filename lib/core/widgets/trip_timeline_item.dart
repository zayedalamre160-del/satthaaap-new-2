import 'package:flutter/material.dart';

/// Reusable timeline item widget for trip tracking screens.
/// Used by both customer and driver tracking screens.
class TripTimelineItem extends StatelessWidget {
  final String title;
  final bool isCompleted;
  final IconData icon;
  final bool isActive;
  final bool isCompact;

  const TripTimelineItem({
    super.key,
    required this.title,
    required this.isCompleted,
    required this.icon,
    this.isActive = false,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isActive
        ? Colors.orange
        : (isCompleted ? Colors.green : Colors.grey[300]!);

    final double size = isCompact ? 28 : 40;
    final double iconSize = isCompact ? 14 : 20;
    final double fontSize = isCompact ? 14 : 16;
    final double spacing = isCompact ? 12 : 16;
    final double verticalPadding = isCompact ? 4 : 8;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: Row(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: activeColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCompleted ? Icons.check : icon,
              color: Colors.white,
              size: iconSize,
            ),
          ),
          SizedBox(width: spacing),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: (isCompleted || isActive)
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: (isCompleted || isActive) ? Colors.black : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
