import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class UpgradeDetailsPanel extends StatelessWidget {
  final LobbyHero hero;
  final int coins;
  final VoidCallback onUpgradePressed;

  const UpgradeDetailsPanel({
    super.key,
    required this.hero,
    required this.coins,
    required this.onUpgradePressed,
  });

  @override
  Widget build(BuildContext context) {
    final isMax = hero.isMaxLevel;
    final cost = hero.upgradeCost;
    final canAfford = !isMax && coins >= cost;
    final nextHero = hero.upgraded();

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 16),
      borderWidth: ResponsiveUtils.scale(context, 3),
      padding: ResponsiveUtils.paddingAll(context, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Level transition banner
                  AppPaintedPanel(
                    cornerLength: ResponsiveUtils.scale(context, 10),
                    borderWidth: ResponsiveUtils.scale(context, 1.8),
                    backgroundColors: const [
                      AppColors.backgroundMid,
                      AppColors.backgroundDark,
                    ],
                    shadowBlur: 3,
                    shadowOffset: const Offset(0, 2),
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: isMax
                          ? [
                              Icon(
                                Icons.workspace_premium_rounded,
                                color: AppColors.accentGold,
                                size: ResponsiveUtils.scale(context, 17),
                              ),
                              SizedBox(
                                width: ResponsiveUtils.width(context, 6),
                              ),
                              AppText(
                                text: 'MAX LEVEL ${hero.level}',
                                fontSize: ResponsiveUtils.fontSize(context, 13),
                                fontWeight: FontWeight.bold,
                                color: AppColors.accentGold,
                                letterSpacing: 1.0,
                              ),
                            ]
                          : [
                              AppText(
                                text: 'LEVEL ${hero.level}',
                                fontSize: ResponsiveUtils.fontSize(context, 13),
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                              SizedBox(
                                width: ResponsiveUtils.width(context, 10),
                              ),
                              Icon(
                                Icons.double_arrow_rounded,
                                color: AppColors.accentGold,
                                size: ResponsiveUtils.scale(context, 16),
                              ),
                              SizedBox(
                                width: ResponsiveUtils.width(context, 10),
                              ),
                              AppText(
                                text: 'LEVEL ${nextHero.level}',
                                fontSize: ResponsiveUtils.fontSize(context, 13),
                                fontWeight: FontWeight.bold,
                                color: AppColors.accentGold,
                              ),
                            ],
                    ),
                  ),

                  SizedBox(height: ResponsiveUtils.height(context, 10)),

                  // Stat upgrades panel
                  AppPaintedPanel(
                    cornerLength: ResponsiveUtils.scale(context, 10),
                    borderWidth: ResponsiveUtils.scale(context, 1.8),
                    backgroundColors: const [
                      AppColors.backgroundDark,
                      AppColors.buttonBlueDark,
                    ],
                    shadowBlur: 3,
                    shadowOffset: const Offset(0, 2),
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _upgradeStatRow(
                          context: context,
                          iconPath: AssetPaths.hpIcon,
                          label: 'Health',
                          currentValue: hero.health,
                          nextValue: nextHero.health,
                          maxValue: hero.maxHealth,
                          barColor: Colors.red,
                          isMax: isMax,
                        ),
                        SizedBox(height: ResponsiveUtils.height(context, 10)),
                        _upgradeStatRow(
                          context: context,
                          iconPath: AssetPaths.shieldIcon,
                          label: 'Defense',
                          currentValue: hero.defense,
                          nextValue: nextHero.defense,
                          maxValue: hero.maxDefense,
                          barColor: const Color(0xFF93D792),
                          isMax: isMax,
                        ),
                        SizedBox(height: ResponsiveUtils.height(context, 10)),
                        _upgradeStatRow(
                          context: context,
                          iconPath: AssetPaths.swordIcon,
                          label: 'Attack',
                          currentValue: hero.attack,
                          nextValue: nextHero.attack,
                          maxValue: hero.maxAttack,
                          barColor: const Color(0xFF7F36F4),
                          isMax: isMax,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: ResponsiveUtils.height(context, 8)),

          // Cost bar
          AppPaintedPanel(
            cornerLength: ResponsiveUtils.scale(context, 9),
            borderWidth: ResponsiveUtils.scale(context, 1.8),
            backgroundColors: const [
              AppColors.backgroundMid,
              AppColors.backgroundDark,
            ],
            shadowBlur: 3,
            shadowOffset: const Offset(0, 2),
            padding: ResponsiveUtils.paddingSymmetric(
              context,
              horizontal: 10,
              vertical: 5,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: isMax
                  ? [
                      Icon(
                        Icons.verified_rounded,
                        color: AppColors.accentGold,
                        size: ResponsiveUtils.scale(context, 15),
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 6)),
                      AppText(
                        text: '${hero.name} is fully upgraded',
                        fontSize: ResponsiveUtils.fontSize(context, 12),
                        fontWeight: FontWeight.bold,
                        color: AppColors.accentGold,
                      ),
                    ]
                  : [
                      AppText(
                        text: 'Upgrade Cost:',
                        fontSize: ResponsiveUtils.fontSize(context, 12),
                        color: AppColors.textPrimary,
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 8)),
                      Image.asset(
                        AssetPaths.coinIcon,
                        width: ResponsiveUtils.scale(context, 17),
                        height: ResponsiveUtils.scale(context, 17),
                        fit: BoxFit.contain,
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 4)),
                      AppText(
                        text: cost.toString(),
                        fontSize: ResponsiveUtils.fontSize(context, 13),
                        fontWeight: FontWeight.bold,
                        color: canAfford
                            ? AppColors.accentGold
                            : AppColors.error,
                      ),
                    ],
            ),
          ),

          SizedBox(height: ResponsiveUtils.height(context, 8)),

          // Upgrade action button
          AppPaintedButton(
            height: ResponsiveUtils.height(context, 38),
            cornerLength: ResponsiveUtils.scale(context, 10),
            borderWidth: ResponsiveUtils.scale(context, 2.5),
            padding: EdgeInsets.zero,
            backgroundColors: isMax
                ? const [AppColors.statsBg, AppColors.backgroundDark]
                : (canAfford
                    ? AppColors.paintedGoldBackgroundColor
                    : const [AppColors.statsBg, AppColors.backgroundDark]),
            onPressed: onUpgradePressed,
            child: AppText(
              text: isMax ? 'MAX LEVEL' : 'UPGRADE ${hero.name.toUpperCase()}',
              fontSize: ResponsiveUtils.fontSize(context, 13.5),
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
              color: canAfford
                  ? AppColors.textOnParchment
                  : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _upgradeStatRow({
    required BuildContext context,
    required String iconPath,
    required String label,
    required double currentValue,
    required double nextValue,
    required double maxValue,
    required Color barColor,
    required bool isMax,
  }) {
    final delta = (nextValue - currentValue).toInt();

    return Row(
      children: [
        SvgPicture.asset(
          iconPath,
          width: ResponsiveUtils.scale(context, 22),
          height: ResponsiveUtils.scale(context, 22),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  AppText(
                    text: label,
                    fontSize: ResponsiveUtils.fontSize(context, 12),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  const Spacer(),
                  AppText(
                    text: '${currentValue.toInt()}',
                    fontSize: ResponsiveUtils.fontSize(context, 12),
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  if (!isMax && delta > 0) ...[
                    SizedBox(width: ResponsiveUtils.width(context, 4)),
                    AppText(
                      text: '→ ${nextValue.toInt()} (+$delta)',
                      fontSize: ResponsiveUtils.fontSize(context, 11.5),
                      fontWeight: FontWeight.bold,
                      color: AppColors.highlightCyan,
                    ),
                  ],
                ],
              ),
              SizedBox(height: ResponsiveUtils.height(context, 4)),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  backgroundColor: AppColors.statsBg,
                  value: maxValue > 0
                      ? (currentValue / maxValue).clamp(0.0, 1.0)
                      : 0.0,
                  minHeight: ResponsiveUtils.height(context, 6),
                  color: barColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
