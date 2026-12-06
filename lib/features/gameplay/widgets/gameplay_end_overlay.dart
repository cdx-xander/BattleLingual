import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

class GameplayEndOverlay extends StatelessWidget {
  final bool isVictory;
  final String mapName;
  final String topicName;
  final int monstersDefeated;
  final int totalMonsters;
  final int correctAnswers;
  final int wrongAnswers;
  final int coinsEarned;
  final VoidCallback onRetryPressed;
  final VoidCallback onLobbyPressed;

  const GameplayEndOverlay({
    super.key,
    required this.isVictory,
    required this.mapName,
    required this.topicName,
    required this.monstersDefeated,
    required this.totalMonsters,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.coinsEarned,
    required this.onRetryPressed,
    required this.onLobbyPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.72),
        child: Center(
          child: SizedBox(
            width: ResponsiveUtils.width(context, 430),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  isVictory
                      ? AssetPaths.victoryBanner
                      : AssetPaths.defeatBanner,
                  height: ResponsiveUtils.height(context, 92),
                  fit: BoxFit.contain,
                ),
                SizedBox(height: ResponsiveUtils.height(context, 8)),
                AppPaintedPanel(
                  cornerLength: ResponsiveUtils.scale(context, 16),
                  borderWidth: ResponsiveUtils.scale(context, 3),
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppText(
                        text: isVictory
                            ? 'You conquered $mapName!'
                            : 'Fallen in $mapName...',
                        fontSize: ResponsiveUtils.fontSize(context, 14),
                        fontWeight: FontWeight.bold,
                        color: isVictory
                            ? AppColors.accentGold
                            : AppColors.error,
                      ),
                      SizedBox(height: ResponsiveUtils.height(context, 10)),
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
                      _summaryRow(
                        context,
                        'Coins Earned',
                        '+$coinsEarned',
                        valueColor: AppColors.accentGold,
                      ),
                      SizedBox(height: ResponsiveUtils.height(context, 14)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          AppImageButton(
                            imagePath: AssetPaths.retryButton,
                            height: ResponsiveUtils.height(context, 42),
                            onPressed: onRetryPressed,
                          ),
                          AppImageButton(
                            imagePath: AssetPaths.lobbyButton,
                            height: ResponsiveUtils.height(context, 42),
                            onPressed: onLobbyPressed,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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
      padding: ResponsiveUtils.paddingSymmetric(context, vertical: 3),
      child: Row(
        children: [
          AppText(
            text: label,
            fontSize: ResponsiveUtils.fontSize(context, 11.5),
            color: AppColors.textPrimary.withValues(alpha: 0.85),
          ),
          const Spacer(),
          AppText(
            text: value,
            fontSize: ResponsiveUtils.fontSize(context, 12),
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ],
      ),
    );
  }
}
