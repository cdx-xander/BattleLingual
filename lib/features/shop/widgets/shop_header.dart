import 'package:battlelingual/core/components/app_image_panel.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

class ShopHeader extends StatelessWidget {
  final String coinAmount;
  final String gemAmount;
  final VoidCallback onHomePressed;

  const ShopHeader({
    super.key,
    required this.coinAmount,
    required this.gemAmount,
    required this.onHomePressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Game logo
        SizedBox(
          width: ResponsiveUtils.width(context, 118),
          height: ResponsiveUtils.height(context, 46),
          child: Image.asset(
            AssetPaths.gameLogo,
            fit: BoxFit.contain,
          ),
        ),

        SizedBox(width: ResponsiveUtils.width(context, 16)),

        // Hero Shop Title Banner
        AppPaintedPanel(
          width: ResponsiveUtils.width(context, 215),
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
              Icon(
                Icons.shield_rounded,
                color: AppColors.accentGold,
                size: ResponsiveUtils.scale(context, 20),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 8)),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppText(
                    text: 'HERO SHOP',
                    color: AppColors.textPrimary,
                    fontSize: ResponsiveUtils.fontSize(context, 18),
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.4,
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

        // Currency panels matching LobbyCurrencySection
        SizedBox(
          height: ResponsiveUtils.height(context, 42),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _currencyPanel(context, AssetPaths.coinPanel, coinAmount),
              SizedBox(width: ResponsiveUtils.width(context, 8)),
              _currencyPanel(context, AssetPaths.gemPanel, gemAmount),
            ],
          ),
        ),

        SizedBox(width: ResponsiveUtils.width(context, 8)),

        // Home button
        AppPaintedButton(
          width: ResponsiveUtils.scale(context, 40),
          height: ResponsiveUtils.scale(context, 40),
          cornerLength: ResponsiveUtils.scale(context, 10),
          borderWidth: ResponsiveUtils.scale(context, 2.5),
          padding: EdgeInsets.zero,
          onPressed: onHomePressed,
          child: Icon(
            Icons.home_rounded,
            color: AppColors.accentGold,
            size: ResponsiveUtils.scale(context, 20),
          ),
        ),
      ],
    );
  }

  Widget _currencyPanel(
    BuildContext context,
    String imagePath,
    String amount,
  ) {
    return AppImagePanel(
      imagePath: imagePath,
      padding: ResponsiveUtils.paddingOnly(
        context,
        left: 34,
        right: 12,
        top: 10,
        bottom: 10,
      ),
      child: Center(
        child: AppText(
          text: amount,
          fontSize: ResponsiveUtils.fontSize(context, 13),
          fontWeight: FontWeight.w600,
          maxLines: 1,
        ),
      ),
    );
  }
}
