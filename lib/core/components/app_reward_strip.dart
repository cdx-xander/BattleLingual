import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Displays Coin, Gem, and EXP amounts side by side using the game's image icons.
class AppRewardStrip extends StatelessWidget {
  final int coins;
  final int gems;
  final int exp;
  final double iconSize;
  final double fontSize;
  final bool showPlusPrefix;

  const AppRewardStrip({
    super.key,
    required this.coins,
    required this.gems,
    required this.exp,
    this.iconSize = 16,
    this.fontSize = 11.5,
    this.showPlusPrefix = true,
  });

  @override
  Widget build(BuildContext context) {
    final prefix = showPlusPrefix ? '+' : '';
    final items = [
      (
        iconPath: AssetPaths.coinIcon,
        label: '$prefix$coins',
        color: AppColors.accentGold,
      ),
      (
        iconPath: AssetPaths.gemIcon,
        label: '$prefix$gems',
        color: AppColors.highlightCyan,
      ),
      (
        iconPath: AssetPaths.expIcon,
        label: '$prefix$exp EXP',
        color: AppColors.buttonGoldLight,
      ),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: items
          .map(
            (item) => Flexible(
              child: Padding(
                padding: ResponsiveUtils.paddingSymmetric(context, horizontal: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        item.iconPath,
                        width: ResponsiveUtils.scale(context, iconSize),
                        height: ResponsiveUtils.scale(context, iconSize),
                        fit: BoxFit.contain,
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 4)),
                      AppText(
                        text: item.label,
                        fontSize: ResponsiveUtils.fontSize(context, fontSize),
                        fontWeight: FontWeight.bold,
                        color: item.color,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
