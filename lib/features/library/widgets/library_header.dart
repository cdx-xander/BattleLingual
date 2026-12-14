import 'package:battlelingual/core/components/app_back_button.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

class LibraryHeader extends StatelessWidget {
  final int masteredCount;
  final int totalCount;
  final bool isSlowSpeech;
  final VoidCallback onToggleSpeechSpeed;
  final Key? backButtonKey;
  final VoidCallback? onBackPressed;

  const LibraryHeader({
    super.key,
    required this.masteredCount,
    required this.totalCount,
    required this.isSlowSpeech,
    required this.onToggleSpeechSpeed,
    this.backButtonKey,
    this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Back button
        AppBackButton(key: backButtonKey, onPressed: onBackPressed),

        SizedBox(width: ResponsiveUtils.width(context, 14)),

        // Library Title Banner
        AppPaintedPanel(
          width: ResponsiveUtils.width(context, 245),
          height: ResponsiveUtils.height(context, 42),
          cornerLength: ResponsiveUtils.scale(context, 12),
          borderWidth: ResponsiveUtils.scale(context, 2.5),
          padding: ResponsiveUtils.paddingSymmetric(
            context,
            horizontal: 14,
            vertical: 4,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                AssetPaths.gameLogo,
                height: ResponsiveUtils.height(context, 24),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 8)),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppText(
                    text: 'SPANISH LIBRARY',
                    color: AppColors.textPrimary,
                    fontSize: ResponsiveUtils.fontSize(context, 16.5),
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    shadows: const [
                      Shadow(
                        color: AppColors.buttonShadow,
                        offset: Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const Spacer(),

        // Speech Speed Toggle
        AppPaintedButton(
          height: ResponsiveUtils.height(context, 38),
          cornerLength: ResponsiveUtils.scale(context, 10),
          borderWidth: ResponsiveUtils.scale(context, 2),
          padding: ResponsiveUtils.paddingSymmetric(
            context,
            horizontal: 10,
            vertical: 4,
          ),
          backgroundColors:
              isSlowSpeech ? AppColors.paintedGoldBackgroundColor : null,
          onPressed: onToggleSpeechSpeed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.record_voice_over_rounded,
                size: ResponsiveUtils.scale(context, 15),
                color: isSlowSpeech
                    ? AppColors.textOnParchment
                    : AppColors.accentGold,
              ),
              SizedBox(width: ResponsiveUtils.width(context, 5)),
              AppText(
                text: isSlowSpeech ? 'SLOW 0.7x' : 'NORMAL 1.0x',
                fontSize: ResponsiveUtils.fontSize(context, 10.5),
                fontWeight: FontWeight.bold,
                color: isSlowSpeech
                    ? AppColors.textOnParchment
                    : AppColors.textPrimary,
                maxLines: 1,
              ),
            ],
          ),
        ),

        SizedBox(width: ResponsiveUtils.width(context, 8)),

        // Mastered Summary Pill
        AppPaintedPanel(
          height: ResponsiveUtils.height(context, 38),
          cornerLength: ResponsiveUtils.scale(context, 10),
          borderWidth: ResponsiveUtils.scale(context, 2),
          padding: ResponsiveUtils.paddingSymmetric(
            context,
            horizontal: 12,
            vertical: 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: AppColors.accentGold,
                size: ResponsiveUtils.scale(context, 16),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              AppText(
                text: 'ES  •  $masteredCount/$totalCount Mastered',
                fontSize: ResponsiveUtils.fontSize(context, 11.5),
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
