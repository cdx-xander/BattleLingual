import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:flutter/material.dart';

class ShopHeroCard extends StatelessWidget {
  final HeroShopItem hero;
  final bool isSelected;
  final VoidCallback onTap;

  const ShopHeroCard({
    super.key,
    required this.hero,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cornerLength = ResponsiveUtils.scale(context, 10);

    return GestureDetector(
      onTap: onTap,
      child: AppPaintedPanel(
        cornerLength: cornerLength,
        borderWidth: ResponsiveUtils.scale(context, isSelected ? 3.2 : 2.0),
        padding: EdgeInsets.all(ResponsiveUtils.scale(context, 2.5)),
        clipChild: true,
        borderColors: isSelected
            ? const [
                AppColors.buttonGoldLight,
                AppColors.buttonGold,
                AppColors.buttonGoldLight,
              ]
            : null,
        shadowColor: isSelected
            ? AppColors.buttonGold.withValues(alpha: 0.75)
            : AppColors.buttonShadow,
        shadowBlur: isSelected ? 12 : 6,
        shadowOffset: isSelected ? Offset.zero : const Offset(0, 4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Hero portrait
            Image.asset(
              hero.imagePath,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),

            // Bottom gradient for clean name and rarity badge readability
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.45, 0.78, 1.0],
                    colors: [
                      Colors.transparent,
                      AppColors.buttonBlueDark.withValues(alpha: 0.75),
                      AppColors.buttonBlueDark.withValues(alpha: 0.96),
                    ],
                  ),
                ),
              ),
            ),

            // Owned badge indicator
            if (hero.isOwned)
              Positioned(
                top: ResponsiveUtils.height(context, 4),
                right: ResponsiveUtils.width(context, 4),
                child: Container(
                  padding: EdgeInsets.all(ResponsiveUtils.scale(context, 2.5)),
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.buttonGoldLight,
                      width: 1.2,
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: AppColors.textPrimary,
                    size: ResponsiveUtils.scale(context, 10),
                  ),
                ),
              ),

            // Name & Rarity badge at bottom
            Positioned(
              left: ResponsiveUtils.width(context, 4),
              right: ResponsiveUtils.width(context, 4),
              bottom: ResponsiveUtils.height(context, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AppText(
                      text: hero.name,
                      fontSize: ResponsiveUtils.fontSize(context, 12),
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      maxLines: 1,
                      shadows: const [
                        Shadow(
                          color: AppColors.buttonShadow,
                          offset: Offset(0, 1),
                          blurRadius: 3,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: ResponsiveUtils.height(context, 2)),
                  AppPaintedPanel(
                    cornerLength: ResponsiveUtils.scale(context, 5),
                    borderWidth: ResponsiveUtils.scale(context, 1.2),
                    backgroundColors: hero.rarity.badgeColors,
                    borderColors: [
                      hero.rarity.accentColor,
                      AppColors.buttonGoldLight,
                      hero.rarity.accentColor,
                    ],
                    shadowBlur: 2,
                    shadowOffset: const Offset(0, 1),
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 8,
                      vertical: 1.5,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AppText(
                        text: hero.rarity.label,
                        fontSize: ResponsiveUtils.fontSize(context, 8),
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: AppColors.textPrimary,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
