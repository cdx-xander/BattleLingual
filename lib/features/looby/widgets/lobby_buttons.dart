import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Responsive medieval Lobby navigation & hero switcher overlay.
class LobbyButtons extends StatelessWidget {
  final VoidCallback onSettingsPressed;
  final VoidCallback onShopPressed;
  final VoidCallback onAchievementsPressed;
  final VoidCallback onLibraryPressed;
  final VoidCallback onUpgradePressed;
  final VoidCallback onPlayPressed;
  final VoidCallback onLeftPressed;
  final VoidCallback onRightPressed;
  final Key? libraryButtonKey;
  final Key? playButtonKey;

  const LobbyButtons({
    super.key,
    required this.onSettingsPressed,
    required this.onShopPressed,
    required this.onAchievementsPressed,
    required this.onLibraryPressed,
    required this.onUpgradePressed,
    required this.onPlayPressed,
    required this.onLeftPressed,
    required this.onRightPressed,
    this.libraryButtonKey,
    this.playButtonKey,
  });

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;

    return Stack(
      children: [
        // Top-right Settings button cleanly aligned with Currency Bar
        Positioned(
          top: ResponsiveUtils.height(context, 18),
          right: ResponsiveUtils.width(context, 22),
          width: ResponsiveUtils.scale(context, 30),
          child: AppImageButton(
            imagePath: AssetPaths.settingsButton,
            onPressed: onSettingsPressed,
          ),
        ),

        // Right-side Shop & Achievements action rail
        Positioned(
          top: ResponsiveUtils.height(context, 100),
          right: ResponsiveUtils.width(context, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: ResponsiveUtils.width(context, 68),
                child: AppImageButton(
                  imagePath: AssetPaths.shopButton,
                  onPressed: onShopPressed,
                ),
              ),
              SizedBox(height: ResponsiveUtils.height(context, 12)),
              SizedBox(
                width: ResponsiveUtils.width(context, 68),
                child: AppImageButton(
                  imagePath: AssetPaths.achievementsButton,
                  onPressed: onAchievementsPressed,
                ),
              ),
            ],
          ),
        ),

        // Left / Right Hero switcher flanking the centered hero symmetrically
        Positioned(
          top: screenH * 0.44,
          left: 0,
          right: 0,
          child: Center(
            child: SizedBox(
              width: ResponsiveUtils.width(context, 350),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    width: ResponsiveUtils.width(context, 40),
                    child: AppImageButton(
                      imagePath: AssetPaths.arrowLeft,
                      sfxPath: AssetPaths.sfxClick,
                      onPressed: onLeftPressed,
                    ),
                  ),
                  SizedBox(
                    width: ResponsiveUtils.width(context, 40),
                    child: AppImageButton(
                      imagePath: AssetPaths.arrowRight,
                      sfxPath: AssetPaths.sfxClick,
                      onPressed: onRightPressed,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        Positioned(
          left:0,
          right: 0,
          bottom: ResponsiveUtils.height(context, 22),
          child: Center(
            child: SizedBox(
              height: ResponsiveUtils.height(context, 48),
              child: AppImageButton(
                imagePath: AssetPaths.upgradeButton,
                onPressed: onUpgradePressed,
              ),
            ),
          ),
        ),

        // Clean bottom navigation dock: Library (left), Upgrade (center), Play (right)
        Positioned(
          left: ResponsiveUtils.width(context, 55),
          right: ResponsiveUtils.width(context, 28),
          bottom: ResponsiveUtils.height(context, 22),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                key: libraryButtonKey,
                width: ResponsiveUtils.width(context, 100),
                child: AppImageButton(
                  imagePath: AssetPaths.libraryButton,
                  onPressed: onLibraryPressed,
                ),
              ),
              const Spacer(),

              const Spacer(),
              SizedBox(
                key: playButtonKey,
                width: ResponsiveUtils.width(context, 168),
                child: AppImageButton(
                  imagePath: AssetPaths.playButton,
                  onPressed: onPlayPressed,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
