import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class LobbyCharacterStats extends StatelessWidget {
  final String characterName;
  final int level;

  final double currentHealth;
  final double maxHealth;

  final double currentDefense;
  final double maxDefense;

  final double currentAttack;
  final double maxAttack;

  const LobbyCharacterStats({
    super.key,
    required this.characterName,
    this.level = 1,
    required this.currentHealth,
    required this.maxHealth,
    required this.currentDefense,
    required this.maxDefense,
    required this.currentAttack,
    required this.maxAttack,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 13),
      borderWidth: 2.3,
      padding: ResponsiveUtils.paddingAll(context, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPaintedPanel(
            cornerLength: ResponsiveUtils.scale(context, 7),
            borderWidth: 1.4,
            backgroundColors: const [
              AppColors.surfaceSlate,
              AppColors.backgroundDark,
            ],
            shadowBlur: 3,
            shadowOffset: const Offset(0, 2),
            padding: ResponsiveUtils.paddingSymmetric(
              context,
              horizontal: 8,
              vertical: 4,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText(
                    text: characterName,
                    fontSize: ResponsiveUtils.fontSize(context, 15.5),
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(width: ResponsiveUtils.width(context, 6)),
                  AppText(
                    text: 'Lv. $level',
                    fontSize: ResponsiveUtils.fontSize(context, 11.5),
                    fontWeight: FontWeight.bold,
                    color: AppColors.accentGold,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: ResponsiveUtils.height(context, 7)),
          Expanded(
            child: _statRow(
              text: 'Health',
              currentValue: currentHealth,
              maxValue: maxHealth,
              color: const Color(0xFFE04856),
              iconPath: AssetPaths.hpIcon,
              context: context,
            ),
          ),
          SizedBox(height: ResponsiveUtils.height(context, 4)),
          Expanded(
            child: _statRow(
              text: 'Defense',
              currentValue: currentDefense,
              maxValue: maxDefense,
              color: const Color(0xFF6CCF7E),
              iconPath: AssetPaths.shieldIcon,
              context: context,
            ),
          ),
          SizedBox(height: ResponsiveUtils.height(context, 4)),
          Expanded(
            child: _statRow(
              text: 'Attack',
              currentValue: currentAttack,
              maxValue: maxAttack,
              color: const Color(0xFF9C66F5),
              iconPath: AssetPaths.swordIcon,
              context: context,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow({
    required String text,
    required double currentValue,
    required double maxValue,
    required Color color,
    required String iconPath,
    required BuildContext context,
  }) {
    return Row(
      children: [
        SvgPicture.asset(
          iconPath,
          width: ResponsiveUtils.scale(context, 24),
          height: ResponsiveUtils.scale(context, 24),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 7)),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: AppText(
                  text: '$text  ${currentValue.toInt()}',
                  fontSize: ResponsiveUtils.fontSize(context, 11.5),
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: ResponsiveUtils.height(context, 3)),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  backgroundColor: AppColors.statsBg,
                  value: maxValue > 0
                      ? (currentValue / maxValue).clamp(0.0, 1.0)
                      : 0.0,
                  minHeight: ResponsiveUtils.height(context, 5),
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
