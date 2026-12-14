import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:flutter/material.dart';

/// Shared medieval twilight scrim backdrop keeping carved plaques crisp and readable.
class AppBackdrop extends StatelessWidget {
  final String imagePath;
  final double topAlpha;
  final double midAlpha;
  final double bottomAlpha;

  const AppBackdrop({
    super.key,
    this.imagePath = AssetPaths.lobbyBackground,
    this.topAlpha = 0.62,
    this.midAlpha = 0.50,
    this.bottomAlpha = 0.74,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            imagePath,
            fit: BoxFit.cover,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.backgroundDark.withValues(alpha: topAlpha),
                  AppColors.backgroundMid.withValues(alpha: midAlpha),
                  AppColors.backgroundDark.withValues(alpha: bottomAlpha),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
