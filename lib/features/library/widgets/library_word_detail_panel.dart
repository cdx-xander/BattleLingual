import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/components/topic_icon_badge.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:flutter/material.dart';

class LibraryWordDetailPanel extends StatelessWidget {
  final LibraryWordItem word;
  final bool isSpeakingWord;
  final bool isSpeakingExample;
  final bool hasPrevious;
  final bool hasNext;
  final VoidCallback onSpeakWord;
  final VoidCallback onSpeakExample;
  final VoidCallback onToggleMastered;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Key? speakButtonKey;

  const LibraryWordDetailPanel({
    super.key,
    required this.word,
    required this.isSpeakingWord,
    required this.isSpeakingExample,
    required this.hasPrevious,
    required this.hasNext,
    required this.onSpeakWord,
    required this.onSpeakExample,
    required this.onToggleMastered,
    required this.onPrevious,
    required this.onNext,
    this.speakButtonKey,
  });

  @override
  Widget build(BuildContext context) {
    final wordTopic = GameStateService.instance.topicById(word.effectiveTopicId);
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 16),
      borderWidth: ResponsiveUtils.scale(context, 3),
      padding: ResponsiveUtils.paddingAll(context, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top badges: Topic & Part of Speech
          Row(
            children: [
              AppPaintedPanel(
                cornerLength: ResponsiveUtils.scale(context, 6),
                borderWidth: ResponsiveUtils.scale(context, 1.4),
                backgroundColors: [
                  wordTopic.accentColor.withValues(alpha: 0.75),
                  AppColors.backgroundDark,
                ],
                shadowBlur: 2,
                shadowOffset: const Offset(0, 1),
                padding: ResponsiveUtils.paddingSymmetric(
                  context,
                  horizontal: 8,
                  vertical: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TopicIconBadge(
                      topic: wordTopic,
                      size: ResponsiveUtils.scale(context, 12),
                      fallbackColor: AppColors.textPrimary,
                      borderRadius: 3,
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 4)),
                    AppText(
                      text: wordTopic.label.toUpperCase(),
                      fontSize: ResponsiveUtils.fontSize(context, 8.5),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.7,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              AppPaintedPanel(
                cornerLength: ResponsiveUtils.scale(context, 6),
                borderWidth: ResponsiveUtils.scale(context, 1.4),
                backgroundColors: const [
                  AppColors.backgroundMid,
                  AppColors.backgroundDark,
                ],
                shadowBlur: 2,
                shadowOffset: const Offset(0, 1),
                padding: ResponsiveUtils.paddingSymmetric(
                  context,
                  horizontal: 8,
                  vertical: 2,
                ),
                child: AppText(
                  text: word.partOfSpeech.toUpperCase(),
                  fontSize: ResponsiveUtils.fontSize(context, 8.5),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                  letterSpacing: 0.7,
                  maxLines: 1,
                ),
              ),
            ],
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: ResponsiveUtils.height(context, 10)),

                  // Main Spanish Word
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AppText(
                      text: word.spanish,
                      fontSize: ResponsiveUtils.fontSize(context, 24),
                      fontWeight: FontWeight.bold,
                      color: AppColors.buttonGoldLight,
                      textAlign: TextAlign.center,
                      shadows: const [
                        Shadow(
                          color: AppColors.buttonShadow,
                          offset: Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: ResponsiveUtils.height(context, 3)),

                  // Phonetic Guide
                  AppText(
                    text: '/ ${word.phonetic} /',
                    fontSize: ResponsiveUtils.fontSize(context, 11.5),
                    color: AppColors.highlightCyan,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),

                  SizedBox(height: ResponsiveUtils.height(context, 6)),

                  // English Meaning
                  AppText(
                    text: word.english,
                    fontSize: ResponsiveUtils.fontSize(context, 14.5),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  SizedBox(height: ResponsiveUtils.height(context, 10)),

                  // Primary TTS Speak Button
                  AppPaintedButton(
                    key: speakButtonKey,
                    height: ResponsiveUtils.height(context, 36),
                    cornerLength: ResponsiveUtils.scale(context, 9),
                    borderWidth: ResponsiveUtils.scale(context, 2.2),
                    backgroundColors: AppColors.paintedGoldBackgroundColor,
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 12,
                      vertical: 4,
                    ),
                    onPressed: onSpeakWord,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.volume_up_rounded,
                          size: ResponsiveUtils.scale(context, 18),
                          color: AppColors.textOnParchment,
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 6)),
                        AppText(
                          text: isSpeakingWord ? 'SPEAKING...' : 'PRONOUNCE (ES)',
                          fontSize: ResponsiveUtils.fontSize(context, 12),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.9,
                          color: AppColors.textOnParchment,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: ResponsiveUtils.height(context, 10)),

                  // Example Sentence Box with its own TTS button
                  AppPaintedPanel(
                    cornerLength: ResponsiveUtils.scale(context, 10),
                    borderWidth: 1.5,
                    backgroundColors: const [
                      AppColors.backgroundDark,
                      AppColors.buttonBlueDark,
                    ],
                    shadowBlur: 3,
                    shadowOffset: const Offset(0, 2),
                    padding: ResponsiveUtils.paddingAll(context, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            AppText(
                              text: 'EXAMPLE SENTENCE',
                              fontSize: ResponsiveUtils.fontSize(context, 9.5),
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.9,
                              color: AppColors.accentGold,
                            ),
                            const Spacer(),
                            AppPaintedButton(
                              width: ResponsiveUtils.scale(context, 28),
                              height: ResponsiveUtils.scale(context, 26),
                              cornerLength: ResponsiveUtils.scale(context, 6),
                              borderWidth: ResponsiveUtils.scale(context, 1.5),
                              padding: EdgeInsets.zero,
                              backgroundColors: isSpeakingExample
                                  ? AppColors.paintedGoldBackgroundColor
                                  : null,
                              onPressed: onSpeakExample,
                              child: Icon(
                                Icons.volume_up_rounded,
                                size: ResponsiveUtils.scale(context, 14),
                                color: isSpeakingExample
                                    ? AppColors.textOnParchment
                                    : AppColors.accentGold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: ResponsiveUtils.height(context, 5)),
                        AppText(
                          text: word.exampleSpanish,
                          fontSize: ResponsiveUtils.fontSize(context, 11.5),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          height: 1.25,
                        ),
                        SizedBox(height: ResponsiveUtils.height(context, 3)),
                        AppText(
                          text: word.exampleEnglish,
                          fontSize: ResponsiveUtils.fontSize(context, 10),
                          color: AppColors.textPrimary.withValues(alpha: 0.8),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          height: 1.25,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: ResponsiveUtils.height(context, 8)),

          // Bottom Stepper & Mastery Toggle
          Row(
            children: [
              AppPaintedButton(
                width: ResponsiveUtils.scale(context, 38),
                height: ResponsiveUtils.height(context, 34),
                cornerLength: ResponsiveUtils.scale(context, 8),
                borderWidth: ResponsiveUtils.scale(context, 1.8),
                padding: EdgeInsets.zero,
                onPressed: hasPrevious ? onPrevious : null,
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: ResponsiveUtils.scale(context, 20),
                  color: hasPrevious
                      ? AppColors.accentGold
                      : AppColors.textPrimary.withValues(alpha: 0.35),
                ),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              Expanded(
                child: AppPaintedButton(
                  height: ResponsiveUtils.height(context, 34),
                  cornerLength: ResponsiveUtils.scale(context, 8),
                  borderWidth: ResponsiveUtils.scale(context, 2),
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 8,
                    vertical: 2,
                  ),
                  backgroundColors: word.isMastered
                      ? const [
                          AppColors.success,
                          AppColors.backgroundDark,
                        ]
                      : null,
                  onPressed: onToggleMastered,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          word.isMastered
                              ? Icons.check_circle_rounded
                              : Icons.bookmark_add_rounded,
                          size: ResponsiveUtils.scale(context, 14),
                          color: word.isMastered
                              ? AppColors.textPrimary
                              : AppColors.accentGold,
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 5)),
                        AppText(
                          text: word.isMastered ? 'MASTERED' : 'MARK MASTERED',
                          fontSize: ResponsiveUtils.fontSize(context, 10.5),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.7,
                          color: AppColors.textPrimary,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              AppPaintedButton(
                width: ResponsiveUtils.scale(context, 38),
                height: ResponsiveUtils.height(context, 34),
                cornerLength: ResponsiveUtils.scale(context, 8),
                borderWidth: ResponsiveUtils.scale(context, 1.8),
                padding: EdgeInsets.zero,
                onPressed: hasNext ? onNext : null,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: ResponsiveUtils.scale(context, 20),
                  color: hasNext
                      ? AppColors.accentGold
                      : AppColors.textPrimary.withValues(alpha: 0.35),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
