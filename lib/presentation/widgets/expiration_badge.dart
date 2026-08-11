import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/ingredient_model.dart';

class ExpirationBadge extends StatelessWidget {
  final IngredientModel ingredient;

  const ExpirationBadge({super.key, required this.ingredient});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color textColor;
    String label;

    final days = ingredient.daysLeft;

    switch (ingredient.freshnessStatus) {
      case FreshnessStatus.fresh:
        bg = AppColors.primaryLight;
        textColor = AppColors.primaryDark;
        label = '$days kun (Yangi)';
        break;
      case FreshnessStatus.useSoon:
        bg = const Color(0xFFFEF3C7);
        textColor = const Color(0xFFB45309);
        label = '$days kun qoldi (Tezroq)';
        break;
      case FreshnessStatus.urgent:
        bg = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFB91C1C);
        label = days < 0 ? 'Muddati o\'tgan!' : 'Shoshilinch (Bugun)';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
