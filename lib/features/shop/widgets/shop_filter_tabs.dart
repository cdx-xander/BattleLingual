import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:flutter/material.dart';

class ShopFilterTabs extends StatelessWidget {
  final HeroShopFilter selectedFilter;
  final ValueChanged<HeroShopFilter> onFilterSelected;

  const ShopFilterTabs({
    super.key,
    required this.selectedFilter,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildTab(
            context: context,
            filter: HeroShopFilter.all,
            label: 'All Heroes',
            icon: Icons.security_rounded,
          ),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 6)),
        Expanded(
          child: _buildTab(
            context: context,
            filter: HeroShopFilter.available,
            label: 'Available',
            icon: Icons.star_rounded,
          ),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 6)),
        Expanded(
          child: _buildTab(
            context: context,
            filter: HeroShopFilter.owned,
            label: 'Owned',
            icon: Icons.check_circle_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildTab({
    required BuildContext context,
    required HeroShopFilter filter,
    required String label,
    required IconData icon,
  }) {
    final isSelected = selectedFilter == filter;

    return AppPaintedButton(
      height: ResponsiveUtils.height(context, 34),
      cornerLength: ResponsiveUtils.scale(context, 9),
      borderWidth: ResponsiveUtils.scale(context, 2),
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 6,
        vertical: 4,
      ),
      backgroundColors:
          isSelected ? AppColors.paintedGoldBackgroundColor : null,
      borderColors: isSelected
          ? [
              AppColors.buttonGoldLight,
              AppColors.buttonGold,
              AppColors.buttonGoldLight,
            ]
          : null,
      onPressed: () => onFilterSelected(filter),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: ResponsiveUtils.scale(context, 14),
              color: isSelected
                  ? AppColors.textOnParchment
                  : AppColors.accentGold,
            ),
            SizedBox(width: ResponsiveUtils.width(context, 4)),
            AppText(
              text: label,
              fontSize: ResponsiveUtils.fontSize(context, 12),
              fontWeight: FontWeight.bold,
              color: isSelected
                  ? AppColors.textOnParchment
                  : AppColors.textPrimary,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}
