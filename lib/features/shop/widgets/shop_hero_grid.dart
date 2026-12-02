import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:battlelingual/features/shop/widgets/shop_hero_card.dart';
import 'package:flutter/material.dart';

class ShopHeroGrid extends StatelessWidget {
  final List<HeroShopItem> heroes;
  final String selectedHeroId;
  final ValueChanged<HeroShopItem> onHeroSelected;

  const ShopHeroGrid({
    super.key,
    required this.heroes,
    required this.selectedHeroId,
    required this.onHeroSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 14),
      borderWidth: ResponsiveUtils.scale(context, 3),
      padding: ResponsiveUtils.paddingAll(context, 8),
      child: heroes.isEmpty
          ? Center(
              child: AppText(
                text: 'No heroes in this category.',
                color: AppColors.textPrimary.withValues(alpha: 0.8),
                fontSize: ResponsiveUtils.fontSize(context, 13),
                textAlign: TextAlign.center,
              ),
            )
          : GridView.builder(
              padding: EdgeInsets.zero,
              itemCount: heroes.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: ResponsiveUtils.width(context, 8),
                mainAxisSpacing: ResponsiveUtils.height(context, 8),
                childAspectRatio: 0.96,
              ),
              itemBuilder: (context, index) {
                final hero = heroes[index];
                return ShopHeroCard(
                  hero: hero,
                  isSelected: hero.id == selectedHeroId,
                  onTap: () => onHeroSelected(hero),
                );
              },
            ),
    );
  }
}
