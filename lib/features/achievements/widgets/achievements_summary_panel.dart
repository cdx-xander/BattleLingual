import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

class AchievementsSummaryPanel extends StatelessWidget {
  final int completedCount;
  final int totalCount;
  final int claimableCount;
  final bool allClaimed;
  final VoidCallback? onClaimAllPressed;

  const AchievementsSummaryPanel({
    super.key,
    required this.completedCount,
    required this.totalCount,
    required this.claimableCount,
    this.allClaimed = false,
    required this.onClaimAllPressed,
  });

  @override
  Widget build(BuildContext context) {
    final progress =
        totalCount > 0 ? (completedCount / totalCount).clamp(0.0, 1.0) : 0.0;

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 12),
      borderWidth: ResponsiveUtils.scale(context, 2.5),
      padding: ResponsiveUtils.paddingAll(context, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AppPaintedPanel(
                width: ResponsiveUtils.scale(context, 34),
                height: ResponsiveUtils.scale(context, 34),
                cornerLength: ResponsiveUtils.scale(context, 8),
                borderWidth: ResponsiveUtils.scale(context, 1.8),
                backgroundColors: const [
                  AppColors.accentAmber,
                  AppColors.backgroundDark,
                ],
                shadowBlur: 3,
                shadowOffset: const Offset(0, 2),
                padding: EdgeInsets.zero,
                child: Center(
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.buttonGoldLight,
                    size: ResponsiveUtils.scale(context, 19),
                  ),
                ),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 8)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: 'PROGRESS',
                      fontSize: ResponsiveUtils.fontSize(context, 10),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                      color: AppColors.accentGold,
                      maxLines: 1,
                    ),
                    AppText(
                      text: '$completedCount / $totalCount Completed (${(progress * 100).round()}%)',
                      fontSize: ResponsiveUtils.fontSize(context, 12),
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: ResponsiveUtils.height(context, 7)),

          ClipRRect(
            borderRadius: BorderRadius.circular(
              ResponsiveUtils.scale(context, 6),
            ),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: ResponsiveUtils.height(context, 7),
              backgroundColor: AppColors.statsBg,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.accentGold,
              ),
            ),
          ),

          SizedBox(height: ResponsiveUtils.height(context, 8)),

          AppPaintedButton(
            height: ResponsiveUtils.height(context, 30),
            cornerLength: ResponsiveUtils.scale(context, 8),
            borderWidth: ResponsiveUtils.scale(context, 2),
            padding: ResponsiveUtils.paddingSymmetric(
              context,
              horizontal: 8,
              vertical: 2,
            ),
            backgroundColors: claimableCount > 0
                ? AppColors.paintedGoldBackgroundColor
                : const [
                    AppColors.backgroundMid,
                    AppColors.backgroundDark,
                  ],
            onPressed: claimableCount > 0 ? onClaimAllPressed : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AppText(
                text: claimableCount > 0
                    ? 'CLAIM ALL ($claimableCount)'
                    : (allClaimed ? 'ALL REWARDS CLAIMED' : '0 READY TO CLAIM'),
                fontSize: ResponsiveUtils.fontSize(context, 10.5),
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                color: claimableCount > 0
                    ? AppColors.textOnParchment
                    : AppColors.textPrimary.withValues(alpha: 0.7),
                maxLines: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
