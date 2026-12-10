import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;

  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedButton(
      borderWidth: ResponsiveUtils.height(context, 3),
      cornerLength: ResponsiveUtils.width(context, 13),
      onPressed: isLoading ? null : onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              SizedBox(
                width: ResponsiveUtils.height(context, 22),
                height: ResponsiveUtils.height(context, 22),
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.accentGold,
                ),
              )
            else
              SvgPicture.asset(
                AssetPaths.googleIcon,
                height: ResponsiveUtils.height(context, 24),
              ),
            SizedBox(width: ResponsiveUtils.width(context, 10)),
            AppText(
              text: isLoading ? 'Signing in...' : 'Continue with Google',
              color: AppColors.textPrimary,
              fontSize: ResponsiveUtils.fontSize(context, 17),
              fontWeight: FontWeight.bold,
            ),
          ],
        ),
      ),
    );
  }
}