import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/user_model.dart';

class LandlordRatingBadge extends StatelessWidget {
  final UserModel landlord;
  final bool showBadge;
  final bool compact;

  const LandlordRatingBadge({
    super.key,
    required this.landlord,
    this.showBadge = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          color: Colors.amber,
          size: 16,
        ),
        const SizedBox(width: 4),
        Text(
          landlord.averageRating.toStringAsFixed(1),
          style: TextStyle(
            fontSize: compact ? 12 : 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontFamily: 'Inter',
          ),
        ),
        const SizedBox(width: 4),
        Text(
          "(${landlord.reviewCount})",
          style: TextStyle(
            fontSize: compact ? 11 : 12,
            color: AppColors.textMuted,
            fontFamily: 'Inter',
          ),
        ),
        if (showBadge && landlord.isTopRated) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.amber.withOpacity(0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events, size: 12, color: Colors.amber),
                SizedBox(width: 4),
                Text(
                  'Top Rated',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.amber,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
        ],
        if (showBadge && landlord.isSuperHost) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.brand.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.brand.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified, size: 12, color: AppColors.brand),
                const SizedBox(width: 4),
                Text(
                  'Super Host',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brand,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}