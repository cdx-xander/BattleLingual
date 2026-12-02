import 'package:battlelingual/core/components/app_image_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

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
      children: [
        _currencyPanel(context, AssetPaths.coinPanel, coinAmount),
        SizedBox(width: ResponsiveUtils.width(context, 10)),  
        _currencyPanel(context,  AssetPaths.gemPanel, gemAmount),
      ],
    );
  }

  AppImagePanel _currencyPanel(BuildContext context, String imagePath, String currencyAmmount) {
    return AppImagePanel(
      imagePath: imagePath,
      padding:ResponsiveUtils.paddingOnly(  context, left: 37, top: 14, bottom:14),
      child: SizedBox(
        child: AppText(
          text: currencyAmmount,
          fontSize: ResponsiveUtils.fontSize(context, 15),
          maxLines: 1,
          textAlign: TextAlign.start,
        ),
      ),
    );
  }
}
