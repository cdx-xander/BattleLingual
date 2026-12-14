import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_reward_strip.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:flutter/material.dart';

class GameplayEndOverlay extends StatelessWidget {
  final bool isVictory;
  final bool isCheckpointVictory;
  final String? checkpointLabel;
  final String? nextMapName;
  final String respawnLabel;
  final String mapName;
  final String topicName;
  final int monstersDefeated;
  final int totalMonsters;
  final int correctAnswers;
  final int wrongAnswers;
  final int coinsEarned;
  final int gemsEarned;
  final int expEarned;
  final List<PracticedWordSummary> practicedWords;
  final VoidCallback? onContinuePressed;
  final VoidCallback onRetryPressed;
  final VoidCallback onLobbyPressed;
  final VoidCallback? onStudyPressed;

  const GameplayEndOverlay({
    super.key,
    required this.isVictory,
    this.isCheckpointVictory = false,
    this.checkpointLabel,
    this.nextMapName,
    this.respawnLabel = 'Start',
    required this.mapName,
    required this.topicName,
    required this.monstersDefeated,
    required this.totalMonsters,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.coinsEarned,
    this.gemsEarned = 0,
    this.expEarned = 0,
    this.practicedWords = const [],
    this.onContinuePressed,
    required this.onRetryPressed,
    required this.onLobbyPressed,
    this.onStudyPressed,
  });

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final showVictoryBanner = isVictory || isCheckpointVictory;
    final hasWords = practicedWords.isNotEmpty;
    final headline = isCheckpointVictory
        ? '${checkpointLabel ?? 'Flag'} Reached on $mapName!'
        : isVictory
            ? 'You conquered $mapName!'
            : 'Fallen in $mapName — respawn at $respawnLabel';
    final continueLabel = isCheckpointVictory
        ? 'Continue'
        : isVictory
            ? (nextMapName != null ? 'Next • $nextMapName' : 'Continue')
            : 'Continue ($respawnLabel)';

    return Positioned.fill(
      child: Container(
        color: AppColors.backgroundDark.withValues(alpha: 0.78),
        padding: ResponsiveUtils.paddingSymmetric(
          context,
          horizontal: 18,
          vertical: 8,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: ResponsiveUtils.width(context, hasWords ? 610 : 480),
              maxHeight: screenH - 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    showVictoryBanner
                        ? AssetPaths.victoryBanner
                        : AssetPaths.defeatBanner,
                    height: ResponsiveUtils.height(context, 56),
                    fit: BoxFit.contain,
                  ),
                  SizedBox(height: ResponsiveUtils.height(context, 4)),
                  AppPaintedPanel(
                    cornerLength: ResponsiveUtils.scale(context, 15),
                    borderWidth: 2.5,
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: AppText(
                            text: headline,
                            textAlign: TextAlign.center,
                            fontSize: ResponsiveUtils.fontSize(context, 13.5),
                            fontWeight: FontWeight.bold,
                            color: showVictoryBanner
                                ? AppColors.accentGold
                                : AppColors.error,
                          ),
                        ),
                        SizedBox(height: ResponsiveUtils.height(context, 8)),
                        if (hasWords)
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 48,
                                  child: _statsAndRewardsColumn(
                                    context,
                                    showVictoryBanner,
                                  ),
                                ),
                                SizedBox(
                                  width: ResponsiveUtils.width(context, 10),
                                ),
                                Expanded(
                                  flex: 52,
                                  child: _wordsRecapSection(context),
                                ),
                              ],
                            ),
                          )
                        else
                          _statsAndRewardsColumn(context, showVictoryBanner),
                        SizedBox(height: ResponsiveUtils.height(context, 10)),
                        _actionButtonsRow(context, continueLabel),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statsAndRewardsColumn(
    BuildContext context,
    bool showVictoryBanner,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPaintedPanel(
          cornerLength: ResponsiveUtils.scale(context, 9),
          borderWidth: 1.4,
          backgroundColors: const [
            AppColors.backgroundDark,
            AppColors.buttonBlueDark,
          ],
          shadowBlur: 2,
          shadowOffset: const Offset(0, 1.5),
          padding: ResponsiveUtils.paddingSymmetric(
            context,
            horizontal: 10,
            vertical: 6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _summaryRow(context, 'Topic', topicName),
              _summaryRow(
                context,
                'Monsters Defeated',
                '$monstersDefeated / $totalMonsters',
              ),
              _summaryRow(
                context,
                'Answers',
                '$correctAnswers Correct  •  $wrongAnswers Wrong',
              ),
            ],
          ),
        ),
        SizedBox(height: ResponsiveUtils.height(context, 7)),
        AppPaintedPanel(
          cornerLength: ResponsiveUtils.scale(context, 9),
          borderWidth: 1.5,
          backgroundColors: const [
            AppColors.backgroundDark,
            AppColors.buttonBlueDark,
          ],
          shadowBlur: 3,
          shadowOffset: const Offset(0, 2),
          padding: ResponsiveUtils.paddingSymmetric(
            context,
            horizontal: 10,
            vertical: 7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText(
                text: isCheckpointVictory
                    ? 'CHECKPOINT PROGRESS'
                    : isVictory
                        ? 'VICTORY REWARDS'
                        : 'DEFEAT REWARDS EARNED',
                fontSize: ResponsiveUtils.fontSize(context, 9.5),
                fontWeight: FontWeight.bold,
                letterSpacing: 0.9,
                color: showVictoryBanner
                    ? AppColors.accentGold
                    : AppColors.highlightCyan,
              ),
              SizedBox(height: ResponsiveUtils.height(context, 4)),
              AppRewardStrip(
                coins: coinsEarned,
                gems: gemsEarned,
                exp: expEarned,
                iconSize: 17,
                fontSize: 12,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actionButtonsRow(BuildContext context, String continueLabel) {
    final buttons = <Widget>[
      if (onContinuePressed != null)
        _uniformButton(
          context,
          key: const ValueKey('end_continue_btn'),
          icon: isCheckpointVictory
              ? Icons.flag_rounded
              : isVictory
                  ? Icons.arrow_forward_rounded
                  : Icons.replay_rounded,
          label: continueLabel,
          highlightGold: true,
          onPressed: onContinuePressed!,
        ),
      if (!isCheckpointVictory)
        _uniformButton(
          context,
          key: const ValueKey('end_retry_btn'),
          icon: Icons.refresh_rounded,
          label: 'Retry',
          onPressed: onRetryPressed,
        ),
      if (onStudyPressed != null && !isCheckpointVictory)
        _uniformButton(
          context,
          key: const ValueKey('end_study_btn'),
          icon: Icons.menu_book_rounded,
          label: 'Study Topic',
          onPressed: onStudyPressed!,
        ),
      _uniformButton(
        context,
        key: const ValueKey('end_lobby_btn'),
        icon: Icons.home_rounded,
        label: 'Lobby',
        onPressed: onLobbyPressed,
      ),
    ];

    final gap = ResponsiveUtils.width(context, 8);
    return Row(
      children: [
        for (int i = 0; i < buttons.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(child: buttons[i]),
        ],
      ],
    );
  }

  Widget _uniformButton(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String label,
    bool highlightGold = false,
    required VoidCallback onPressed,
  }) {
    final fgColor =
        highlightGold ? AppColors.textOnParchment : AppColors.textPrimary;
    return AppPaintedButton(
      key: key,
      height: ResponsiveUtils.height(context, 38),
      cornerLength: ResponsiveUtils.scale(context, 9),
      borderWidth: ResponsiveUtils.scale(context, 2.0),
      backgroundColors:
          highlightGold ? AppColors.paintedGoldBackgroundColor : null,
      borderColors: highlightGold
          ? const [
              AppColors.buttonGoldLight,
              AppColors.accentGold,
              AppColors.buttonGoldLight,
            ]
          : null,
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 10,
        vertical: 4,
      ),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: ResponsiveUtils.scale(context, 15),
              color: highlightGold
                  ? AppColors.textOnParchment
                  : AppColors.accentGold,
            ),
            SizedBox(width: ResponsiveUtils.width(context, 5)),
            AppText(
              text: label,
              fontSize: ResponsiveUtils.fontSize(context, 11),
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _wordsRecapSection(BuildContext context) {
    final missedCount = practicedWords.where((w) => w.hadMistake).length;
    final visibleList = practicedWords.take(6).toList();

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 9),
      borderWidth: 1.4,
      backgroundColors: const [
        AppColors.backgroundDark,
        AppColors.buttonBlueDark,
      ],
      shadowBlur: 2,
      shadowOffset: const Offset(0, 1.5),
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 10,
        vertical: 7,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            text: missedCount > 0
                ? 'WORDS TO REVIEW ($missedCount missed)'
                : 'WORDS MASTERED IN BATTLE',
            fontSize: ResponsiveUtils.fontSize(context, 9),
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color:
                missedCount > 0 ? AppColors.accentAmber : AppColors.success,
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          Wrap(
            spacing: ResponsiveUtils.width(context, 5),
            runSpacing: ResponsiveUtils.height(context, 5),
            children: visibleList.map((entry) {
              final isMissed = entry.hadMistake;
              final badgeColor =
                  isMissed ? AppColors.accentAmber : AppColors.success;
              return Container(
                padding: ResponsiveUtils.paddingSymmetric(
                  context,
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: badgeColor.withValues(alpha: 0.55),
                    width: 0.9,
                  ),
                ),
                child: AppText(
                  text: '${entry.word.spanish} = ${entry.word.english}',
                  fontSize: ResponsiveUtils.fontSize(context, 8.8),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    Color valueColor = AppColors.textPrimary,
  }) {
    return Padding(
      padding: ResponsiveUtils.paddingSymmetric(context, vertical: 2),
      child: Row(
        children: [
          AppText(
            text: label,
            fontSize: ResponsiveUtils.fontSize(context, 10.5),
            color: AppColors.textMuted,
          ),
          SizedBox(width: ResponsiveUtils.width(context, 8)),
          Expanded(
            child: AppText(
              text: value,
              textAlign: TextAlign.right,
              fontSize: ResponsiveUtils.fontSize(context, 10.5),
              fontWeight: FontWeight.bold,
              color: valueColor,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
