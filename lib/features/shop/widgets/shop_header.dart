import 'package:battlelingual/core/components/app_back_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/widgets/lobby_currency_section.dart';
import 'package:flutter/material.dart';

class ShopHeader extends StatelessWidget {
  final String coinAmount;
  final String gemAmount;

  const ShopHeader({
    super.key,
    required this.coinAmount,
    required this.gemAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Back button
        AppBackButton(),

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

              Image.asset(
                AssetPaths.gameLogo,
                height: ResponsiveUtils.height(context, 24),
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
        LobbyCurrencySection(
          coinAmount: coinAmount,
          gemAmount: gemAmount,
        ),
        SizedBox(width: ResponsiveUtils.width(context, 8)),
      ],
    );
  }
}
