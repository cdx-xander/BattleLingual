import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:flutter/material.dart';

class LibraryWordCard extends StatelessWidget {
  final LibraryWordItem word;
  final bool isSelected;
  final bool isSpeaking;
  final VoidCallback onTap;
  final VoidCallback onSpeakPressed;

  const LibraryWordCard({
    super.key,
    required this.word,
    required this.isSelected,
    required this.isSpeaking,
    required this.onTap,
    required this.onSpeakPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AppPaintedPanel(
        cornerLength: ResponsiveUtils.scale(context, 9),
        borderWidth: ResponsiveUtils.scale(context, isSelected ? 2.8 : 1.8),
        borderColors: isSelected
            ? const [
                AppColors.buttonGoldLight,
                AppColors.buttonGold,
                AppColors.buttonGoldLight,
              ]
            : null,
        shadowColor: isSelected
            ? AppColors.buttonGold.withValues(alpha: 0.55)
            : AppColors.buttonShadow,
        shadowBlur: isSelected ? 9 : 4,
        shadowOffset: isSelected ? Offset.zero : const Offset(0, 3),
        padding: ResponsiveUtils.paddingSymmetric(
          context,
          horizontal: 8,
          vertical: 6,
        ),
        child: Row(
          children: [
            // Dedicated Text-to-Speech Button
            AppPaintedButton(
              width: ResponsiveUtils.scale(context, 34),
              height: ResponsiveUtils.scale(context, 34),
              cornerLength: ResponsiveUtils.scale(context, 8),
              borderWidth: ResponsiveUtils.scale(context, 1.8),
              padding: EdgeInsets.zero,
              backgroundColors:
                  isSpeaking ? AppColors.paintedGoldBackgroundColor : null,
              onPressed: onSpeakPressed,
              child: Icon(
                Icons.volume_up_rounded,
                size: ResponsiveUtils.scale(context, 17),
                color: isSpeaking
                    ? AppColors.textOnParchment
                    : AppColors.accentGold,
              ),
            ),

            SizedBox(width: ResponsiveUtils.width(context, 9)),

            // Spanish word, English meaning & phonetic hint
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: AppText(
                          text: word.spanish,
                          fontSize: ResponsiveUtils.fontSize(context, 13.5),
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.buttonGoldLight
                              : AppColors.textPrimary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 6)),
                      AppText(
                        text: '[${word.phonetic}]',
                        fontSize: ResponsiveUtils.fontSize(context, 9),
                        color: AppColors.highlightCyan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  SizedBox(height: ResponsiveUtils.height(context, 1)),
                  AppText(
                    text: word.english,
                    fontSize: ResponsiveUtils.fontSize(context, 10.5),
                    color: AppColors.textPrimary.withValues(alpha: 0.88),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            SizedBox(width: ResponsiveUtils.width(context, 6)),

            // Mastery status icon
            Icon(
              word.isMastered
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: ResponsiveUtils.scale(context, 16),
              color: word.isMastered
                  ? AppColors.success
                  : AppColors.textPrimary.withValues(alpha: 0.35),
            ),
          ],
        ),
      ),
    );
  }
}
