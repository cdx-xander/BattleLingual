import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/achievements/models/achievement_item.dart';
import 'package:flutter/material.dart';

class AchievementsFilterTabs extends StatelessWidget {
  final AchievementCategory selectedCategory;
  final ValueChanged<AchievementCategory> onCategorySelected;

  const AchievementsFilterTabs({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: AchievementCategory.values.map((category) {
        final isSelected = category == selectedCategory;
        final isLast = category == AchievementCategory.values.last;

        return Padding(
          padding: EdgeInsets.only(
            bottom: isLast ? 0 : ResponsiveUtils.height(context, 5),
          ),
          child: AppPaintedButton(
            height: ResponsiveUtils.height(context, 31),
            cornerLength: ResponsiveUtils.scale(context, 9),
            borderWidth: ResponsiveUtils.scale(context, 2),
            padding: ResponsiveUtils.paddingSymmetric(
              context,
              horizontal: 10,
              vertical: 2,
            ),
            backgroundColors:
                isSelected ? AppColors.paintedGoldBackgroundColor : null,
            borderColors: isSelected
                ? const [
                    AppColors.buttonGoldLight,
                    AppColors.buttonGold,
                    AppColors.buttonGoldLight,
                  ]
                : null,
            onPressed: () => onCategorySelected(category),
            child: Row(
              children: [
                Icon(
                  category.icon,
                  size: ResponsiveUtils.scale(context, 15),
                  color: isSelected
                      ? AppColors.textOnParchment
                      : AppColors.accentGold,
                ),
                SizedBox(width: ResponsiveUtils.width(context, 8)),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AppText(
                      text: category.label,
                      fontSize: ResponsiveUtils.fontSize(context, 12),
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? AppColors.textOnParchment
                          : AppColors.textPrimary,
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
