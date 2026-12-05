import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:flutter/material.dart';

class UpgradeHeroPanel extends StatelessWidget {
  final LobbyHero hero;
  final Animation<double> scaleAnimation;

  const UpgradeHeroPanel({
    super.key,
    required this.hero,
    required this.scaleAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 16),
      borderWidth: ResponsiveUtils.scale(context, 3),
      padding: ResponsiveUtils.paddingAll(context, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppText(
                    text: hero.name,
                    fontSize: ResponsiveUtils.fontSize(context, 22),
                    fontWeight: FontWeight.bold,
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
              SizedBox(width: ResponsiveUtils.width(context, 8)),
              AppPaintedPanel(
                cornerLength: ResponsiveUtils.scale(context, 8),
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
                  vertical: 3,
                ),
                child: AppText(
                  text: 'Lv. ${hero.level}/${LobbyHero.maxLevel}',
                  fontSize: ResponsiveUtils.fontSize(context, 11.5),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                ),
              ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 8)),
          Expanded(
            child: AppPaintedPanel(
              cornerLength: ResponsiveUtils.scale(context, 12),
              borderWidth: ResponsiveUtils.scale(context, 2),
              backgroundColors: [
                AppColors.backgroundMid.withValues(alpha: 0.45),
                AppColors.buttonBlueDark.withValues(alpha: 0.8),
              ],
              shadowBlur: 4,
              shadowOffset: const Offset(0, 2),
              padding: ResponsiveUtils.paddingAll(context, 10),
              clipChild: true,
              child: ScaleTransition(
                scale: scaleAnimation,
                alignment: Alignment.bottomCenter,
                child: Image.asset(
                  hero.gifPath,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
