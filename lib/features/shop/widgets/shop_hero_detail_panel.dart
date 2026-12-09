import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ShopHeroDetailPanel extends StatelessWidget {
  final HeroShopItem hero;
  final bool isEquipped;
  final VoidCallback onActionPressed;

  const ShopHeroDetailPanel({
    super.key,
    required this.hero,
    required this.isEquipped,
    required this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 16),
      borderWidth: ResponsiveUtils.scale(context, 3),
      padding: ResponsiveUtils.paddingAll(context, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left hero portrait showcase
          SizedBox(
            width: ResponsiveUtils.width(context, 185),
            child: AppPaintedPanel(
              cornerLength: ResponsiveUtils.scale(context, 12),
              borderWidth: ResponsiveUtils.scale(context, 2.5),
              padding: EdgeInsets.all(ResponsiveUtils.scale(context, 3)),
              clipChild: true,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    hero.imagePath,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.65, 1.0],
                          colors: [
                            Colors.transparent,
                            AppColors.buttonBlueDark.withValues(alpha: 0.75),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (hero.isOwned)
                    Positioned(
                      top: ResponsiveUtils.height(context, 8),
                      left: ResponsiveUtils.width(context, 8),
                      child: AppPaintedPanel(
                        cornerLength: ResponsiveUtils.scale(context, 6),
                        borderWidth: ResponsiveUtils.scale(context, 1.5),
                        backgroundColors: const [
                          AppColors.success,
                          AppColors.backgroundDark,
                        ],
                        padding: ResponsiveUtils.paddingSymmetric(
                          context,
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: AppText(
                          text: isEquipped ? 'ACTIVE' : 'OWNED',
                          fontSize: ResponsiveUtils.fontSize(context, 9),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          SizedBox(width: ResponsiveUtils.width(context, 12)),

          // Right hero details, stats, skill, price & action
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Hero name
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AppText(
                            text: hero.name,
                            fontSize: ResponsiveUtils.fontSize(context, 22),
                            fontWeight: FontWeight.bold,
                            textAlign: TextAlign.center,
                            shadows: const [
                              Shadow(
                                color: AppColors.buttonShadow,
                                offset: Offset(0, 2),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: ResponsiveUtils.height(context, 3)),

                        // Rarity pill
                        Center(
                          child: AppPaintedPanel(
                            cornerLength: ResponsiveUtils.scale(context, 7),
                            borderWidth: ResponsiveUtils.scale(context, 1.5),
                            backgroundColors: hero.rarity.badgeColors,
                            borderColors: [
                              hero.rarity.accentColor,
                              AppColors.buttonGoldLight,
                              hero.rarity.accentColor,
                            ],
                            shadowBlur: 4,
                            shadowOffset: const Offset(0, 2),
                            padding: ResponsiveUtils.paddingSymmetric(
                              context,
                              horizontal: 14,
                              vertical: 2,
                            ),
                            child: AppText(
                              text: '◆  ${hero.rarity.label}  ◆',
                              fontSize: ResponsiveUtils.fontSize(context, 9.5),
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                              maxLines: 1,
                            ),
                          ),
                        ),

                        SizedBox(height: ResponsiveUtils.height(context, 6)),

                        // Lore description
                        AppText(
                          text: hero.description,
                          fontSize: ResponsiveUtils.fontSize(context, 10),
                          color: AppColors.textPrimary.withValues(alpha: 0.9),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          height: 1.25,
                        ),

                        SizedBox(height: ResponsiveUtils.height(context, 6)),

                        // Stats container
                        AppPaintedPanel(
                          cornerLength: ResponsiveUtils.scale(context, 9),
                          borderWidth: ResponsiveUtils.scale(context, 1.8),
                          backgroundColors: const [
                            AppColors.backgroundDark,
                            AppColors.buttonBlueDark,
                          ],
                          shadowBlur: 3,
                          shadowOffset: const Offset(0, 2),
                          padding: ResponsiveUtils.paddingSymmetric(
                            context,
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _statRow(
                                context: context,
                                iconPath: AssetPaths.hpIcon,
                                label: 'Health',
                                value: hero.health.toString(),
                              ),
                              SizedBox(
                                height: ResponsiveUtils.height(context, 4),
                              ),
                              _statRow(
                                context: context,
                                iconPath: AssetPaths.shieldIcon,
                                label: 'Defense',
                                value: hero.defense.toString(),
                              ),
                              SizedBox(
                                height: ResponsiveUtils.height(context, 4),
                              ),
                              _statRow(
                                context: context,
                                iconPath: AssetPaths.swordIcon,
                                label: 'Damage',
                                value: hero.damage.toString(),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: ResponsiveUtils.height(context, 6)),

                        // Background history section header
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 1,
                                color:
                                    AppColors.accentGold.withValues(alpha: 0.55),
                              ),
                            ),
                            Padding(
                              padding: ResponsiveUtils.paddingSymmetric(
                                context,
                                horizontal: 8,
                              ),
                              child: AppText(
                                text: 'Background Story',
                                fontSize:
                                    ResponsiveUtils.fontSize(context, 10.5),
                                fontWeight: FontWeight.bold,
                                color: AppColors.accentGold,
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 1,
                                color:
                                    AppColors.accentGold.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: ResponsiveUtils.height(context, 4)),

                        // Background history details
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            AppPaintedPanel(
                              width: ResponsiveUtils.scale(context, 34),
                              height: ResponsiveUtils.scale(context, 34),
                              cornerLength: ResponsiveUtils.scale(context, 8),
                              borderWidth: ResponsiveUtils.scale(context, 1.8),
                              backgroundColors: const [
                                AppColors.accentAmber,
                                AppColors.backgroundDark,
                              ],
                              shadowBlur: 3,
                              shadowOffset: const Offset(0, 2),
                              padding: EdgeInsets.zero,
                              child: Center(
                                child: Icon(
                                  hero.loreIcon,
                                  color: AppColors.buttonGoldLight,
                                  size: ResponsiveUtils.scale(context, 18),
                                ),
                              ),
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 8)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppText(
                                    text: hero.loreTitle,
                                    fontSize:
                                        ResponsiveUtils.fontSize(context, 11.5),
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accentGold,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  AppText(
                                    text: hero.backgroundHistory,
                                    fontSize:
                                        ResponsiveUtils.fontSize(context, 9.2),
                                    color: AppColors.textPrimary
                                        .withValues(alpha: 0.9),
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                    height: 1.18,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: ResponsiveUtils.height(context, 6)),

                // Price / Owned status bar
                AppPaintedPanel(
                  cornerLength: ResponsiveUtils.scale(context, 9),
                  borderWidth: ResponsiveUtils.scale(context, 1.8),
                  backgroundColors: const [
                    AppColors.backgroundMid,
                    AppColors.backgroundDark,
                  ],
                  shadowBlur: 3,
                  shadowOffset: const Offset(0, 2),
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: hero.isOwned
                        ? [
                            Icon(
                              Icons.verified_rounded,
                              color: AppColors.accentGold,
                              size: ResponsiveUtils.scale(context, 15),
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 6)),
                            Flexible(
                              child: AppText(
                                text: isEquipped
                                    ? 'Currently Equipped'
                                    : 'Owned Hero',
                                fontSize: ResponsiveUtils.fontSize(context, 12),
                                fontWeight: FontWeight.bold,
                                color: AppColors.accentGold,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ]
                        : [
                            AppText(
                              text: 'Price:',
                              fontSize: ResponsiveUtils.fontSize(context, 12),
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 6)),
                            Image.asset(
                              AssetPaths.gemIcon,
                              width: ResponsiveUtils.scale(context, 16),
                              height: ResponsiveUtils.scale(context, 16),
                              fit: BoxFit.contain,
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 4)),
                            AppText(
                              text: hero.price.toString(),
                              fontSize: ResponsiveUtils.fontSize(context, 13),
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ],
                  ),
                ),

                SizedBox(height: ResponsiveUtils.height(context, 6)),

                // Purchase / Select button
                AppPaintedButton(
                  height: ResponsiveUtils.height(context, 36),
                  cornerLength: ResponsiveUtils.scale(context, 10),
                  borderWidth: ResponsiveUtils.scale(context, 2.5),
                  padding: EdgeInsets.zero,
                  backgroundColors: hero.isOwned
                      ? (isEquipped
                          ? const [
                              AppColors.success,
                              AppColors.backgroundDark,
                            ]
                          : null)
                      : AppColors.paintedGoldBackgroundColor,
                  onPressed: onActionPressed,
                  child: AppText(
                    text: hero.isOwned
                        ? (isEquipped ? 'EQUIPPED' : 'SELECT HERO')
                        : 'PURCHASE',
                    fontSize: ResponsiveUtils.fontSize(context, 14),
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: hero.isOwned
                        ? AppColors.textPrimary
                        : AppColors.textOnParchment,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow({
    required BuildContext context,
    required String iconPath,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        SvgPicture.asset(
          iconPath,
          width: ResponsiveUtils.scale(context, 15),
          height: ResponsiveUtils.scale(context, 15),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 8)),
        AppText(
          text: label,
          fontSize: ResponsiveUtils.fontSize(context, 11),
          color: AppColors.textPrimary.withValues(alpha: 0.9),
        ),
        const Spacer(),
        AppText(
          text: value,
          fontSize: ResponsiveUtils.fontSize(context, 11.5),
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ],
    );
  }
}
