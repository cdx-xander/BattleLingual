import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/achievements/models/achievement_item.dart';
import 'package:battlelingual/features/achievements/widgets/achievements_card.dart';
import 'package:flutter/material.dart';

class AchievementsList extends StatelessWidget {
  final List<AchievementItem> achievements;
  final ValueChanged<AchievementItem> onClaimPressed;

  const AchievementsList({
    super.key,
    required this.achievements,
    required this.onClaimPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 16),
      borderWidth: ResponsiveUtils.scale(context, 3),
      padding: ResponsiveUtils.paddingAll(context, 10),
      child: achievements.isEmpty
          ? Center(
              child: AppText(
                text: 'No achievements in this category.',
                color: AppColors.textPrimary.withValues(alpha: 0.8),
                fontSize: ResponsiveUtils.fontSize(context, 14),
                textAlign: TextAlign.center,
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: achievements.length,
              separatorBuilder: (context, index) => SizedBox(
                height: ResponsiveUtils.height(context, 8),
              ),
              itemBuilder: (context, index) {
                final item = achievements[index];
                return AchievementsCard(
                  achievement: item,
                  onClaimPressed: () => onClaimPressed(item),
                );
              },
            ),
    );
  }
}
