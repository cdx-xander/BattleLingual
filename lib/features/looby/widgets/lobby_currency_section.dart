import 'package:battlelingual/core/components/app_image_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Displays the medieval coin & gem banner panels cleanly sized and aligned.
class LobbyCurrencySection extends StatelessWidget {
  final String coinAmount;
  final String gemAmount;

  const LobbyCurrencySection({
    super.key,
    required this.coinAmount,
    required this.gemAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _currencyPanel(context, AssetPaths.coinPanel, coinAmount),
        SizedBox(width: ResponsiveUtils.width(context, 8)),
        _currencyPanel(context, AssetPaths.gemPanel, gemAmount),
      ],
    );
  }

  Widget _currencyPanel(
    BuildContext context,
    String imagePath,
    String currencyAmount,
  ) {
    return AppImagePanel(
      imagePath: imagePath,
      height: ResponsiveUtils.height(context, 42),
      padding: ResponsiveUtils.paddingOnly(
        context,
        left: 38,
        right: 14,
        top: 6,
        bottom: 6,
      ),
      child: Center(
        child: AppText(
          text: currencyAmount,
          fontSize: ResponsiveUtils.fontSize(context, 14),
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
          maxLines: 1,
          shadows: const [
            Shadow(
              color: AppColors.buttonShadow,
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }
}
