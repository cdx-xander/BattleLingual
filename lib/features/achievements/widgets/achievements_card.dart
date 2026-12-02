import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/achievements/models/achievement_item.dart';
import 'package:flutter/material.dart';

class AchievementsCard extends StatelessWidget {
  final AchievementItem achievement;
  final VoidCallback onClaimPressed;

  const AchievementsCard({
    super.key,
    required this.achievement,
    required this.onClaimPressed,
  });

  @override
  Widget build(BuildContext context) {
    final canClaim = achievement.canClaim;
    final isClaimed = achievement.isClaimed;

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 10),
      borderWidth: ResponsiveUtils.scale(context, canClaim ? 2.8 : 2.0),
      backgroundColors: isClaimed
          ? [
              AppColors.buttonBlueMid.withValues(alpha: 0.85),
              AppColors.backgroundDark,
            ]
          : null,
      borderColors: canClaim
          ? const [
              AppColors.buttonGoldLight,
              AppColors.buttonGold,
              AppColors.buttonGoldLight,
            ]
          : null,
      shadowColor: canClaim
          ? AppColors.buttonGold.withValues(alpha: 0.55)
          : AppColors.buttonShadow,
      shadowBlur: canClaim ? 10 : 5,
      shadowOffset: canClaim ? Offset.zero : const Offset(0, 3),
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 10,
        vertical: 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Trophy / category icon badge
          AppPaintedPanel(
            width: ResponsiveUtils.scale(context, 46),
            height: ResponsiveUtils.scale(context, 46),
            cornerLength: ResponsiveUtils.scale(context, 9),
            borderWidth: ResponsiveUtils.scale(context, 2),
            backgroundColors: [
              achievement.category.accentColor.withValues(alpha: 0.8),
              AppColors.backgroundDark,
            ],
            shadowBlur: 3,
            shadowOffset: const Offset(0, 2),
            padding: EdgeInsets.zero,
            child: Center(
              child: Icon(
                achievement.icon,
                color: isClaimed
                    ? AppColors.textPrimary.withValues(alpha: 0.75)
                    : AppColors.buttonGoldLight,
                size: ResponsiveUtils.scale(context, 22),
              ),
            ),
          ),

          SizedBox(width: ResponsiveUtils.width(context, 10)),

          // Title, category pill, description & progress bar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: AppText(
                        text: achievement.title,
                        fontSize: ResponsiveUtils.fontSize(context, 13.5),
                        fontWeight: FontWeight.bold,
                        color: canClaim
                            ? AppColors.buttonGoldLight
                            : AppColors.textPrimary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 6)),
                    AppPaintedPanel(
                      cornerLength: ResponsiveUtils.scale(context, 4),
                      borderWidth: ResponsiveUtils.scale(context, 1.2),
                      backgroundColors: [
                        achievement.category.accentColor
                            .withValues(alpha: 0.75),
                        AppColors.backgroundDark,
                      ],
                      shadowBlur: 0,
                      shadowOffset: Offset.zero,
                      padding: ResponsiveUtils.paddingSymmetric(
                        context,
                        horizontal: 6,
                        vertical: 1,
                      ),
                      child: AppText(
                        text: achievement.category.shortLabel,
                        fontSize: ResponsiveUtils.fontSize(context, 7.5),
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: ResponsiveUtils.height(context, 2)),

                AppText(
                  text: achievement.description,
                  fontSize: ResponsiveUtils.fontSize(context, 10),
                  color: AppColors.textPrimary.withValues(alpha: 0.88),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                SizedBox(height: ResponsiveUtils.height(context, 5)),

                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          ResponsiveUtils.scale(context, 5),
                        ),
                        child: LinearProgressIndicator(
                          value: achievement.progressRatio,
                          minHeight: ResponsiveUtils.height(context, 6),
                          backgroundColor: AppColors.statsBg,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            achievement.isCompleted
                                ? AppColors.success
                                : AppColors.accentGold,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 8)),
                    AppText(
                      text:
                          '${achievement.currentProgress}/${achievement.targetProgress}',
                      fontSize: ResponsiveUtils.fontSize(context, 10),
                      fontWeight: FontWeight.bold,
                      color: achievement.isCompleted
                          ? AppColors.accentGold
                          : AppColors.textPrimary,
                      maxLines: 1,
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(width: ResponsiveUtils.width(context, 10)),

          // Reward & Claim action column
          SizedBox(
            width: ResponsiveUtils.width(context, 96),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      achievement.rewardType == AchievementRewardType.gems
                          ? Icons.diamond_rounded
                          : Icons.monetization_on_rounded,
                      color:
                          achievement.rewardType == AchievementRewardType.gems
                              ? AppColors.highlightCyan
                              : AppColors.accentGold,
                      size: ResponsiveUtils.scale(context, 13),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 4)),
                    AppText(
                      text: '+${achievement.rewardAmount}',
                      fontSize: ResponsiveUtils.fontSize(context, 11),
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      maxLines: 1,
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveUtils.height(context, 4)),
                AppPaintedButton(
                  height: ResponsiveUtils.height(context, 28),
                  cornerLength: ResponsiveUtils.scale(context, 7),
                  borderWidth: ResponsiveUtils.scale(context, 1.8),
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 6,
                    vertical: 2,
                  ),
                  backgroundColors: canClaim
                      ? AppColors.paintedGoldBackgroundColor
                      : isClaimed
                          ? const [
                              AppColors.success,
                              AppColors.backgroundDark,
                            ]
                          : const [
                              AppColors.backgroundMid,
                              AppColors.backgroundDark,
                            ],
                  onPressed: canClaim ? onClaimPressed : null,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AppText(
                      text: canClaim
                          ? 'CLAIM'
                          : isClaimed
                              ? 'CLAIMED'
                              : '${(achievement.progressRatio * 100).round()}%',
                      fontSize: ResponsiveUtils.fontSize(context, 10.5),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.7,
                      color: canClaim
                          ? AppColors.textOnParchment
                          : AppColors.textPrimary,
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
