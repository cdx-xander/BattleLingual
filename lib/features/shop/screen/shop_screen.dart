import 'package:battlelingual/core/components/app_back_button.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:battlelingual/features/shop/widgets/shop_background.dart';
import 'package:battlelingual/features/shop/widgets/shop_filter_tabs.dart';
import 'package:battlelingual/features/shop/widgets/shop_header.dart';
import 'package:battlelingual/features/shop/widgets/shop_hero_detail_panel.dart';
import 'package:battlelingual/features/shop/widgets/shop_hero_grid.dart';
import 'package:flutter/material.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late List<HeroShopItem> _heroes;
  HeroShopFilter _selectedFilter = HeroShopFilter.all;
  late String _selectedHeroId;
  late String _equippedHeroId;

  final int _coins = 12500;
  int _gems = 1500;

  @override
  void initState() {
    super.initState();
    _heroes = List<HeroShopItem>.from(defaultHeroShopItems);
    _selectedHeroId = _heroes.first.id;
    _equippedHeroId = _heroes
        .firstWhere(
          (hero) => hero.isOwned,
          orElse: () => _heroes.first,
        )
        .id;
  }

  List<HeroShopItem> get _filteredHeroes {
    switch (_selectedFilter) {
      case HeroShopFilter.all:
        return _heroes;
      case HeroShopFilter.available:
        return _heroes.where((hero) => !hero.isOwned).toList();
      case HeroShopFilter.owned:
        return _heroes.where((hero) => hero.isOwned).toList();
    }
  }

  HeroShopItem get _selectedHero {
    return _heroes.firstWhere(
      (hero) => hero.id == _selectedHeroId,
      orElse: () => _heroes.first,
    );
  }

  void _onFilterChanged(HeroShopFilter filter) {
    setState(() {
      _selectedFilter = filter;
      final visible = _filteredHeroes;
      if (visible.isNotEmpty &&
          !visible.any((hero) => hero.id == _selectedHeroId)) {
        _selectedHeroId = visible.first.id;
      }
    });
  }

  void _onHeroActionPressed(HeroShopItem hero) {
    if (hero.isOwned) {
      if (_equippedHeroId == hero.id) return;
      setState(() => _equippedHeroId = hero.id);
      _showFeedback('${hero.name} selected!', AppColors.success);
      return;
    }

    if (_gems < hero.price) {
      _showFeedback(
        'Not enough gems to unlock ${hero.name}.',
        AppColors.error,
      );
      return;
    }

    setState(() {
      _gems -= hero.price;
      _heroes = _heroes
          .map((item) =>
              item.id == hero.id ? item.copyWith(isOwned: true) : item)
          .toList();
      _equippedHeroId = hero.id;
    });
    _showFeedback('${hero.name} unlocked!', AppColors.success);
  }

  void _showFeedback(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  String _formatAmount(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      final reverseIndex = text.length - i;
      buffer.write(text[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final visibleHeroes = _filteredHeroes;
    final activeHero = _selectedHero;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // BACKGROUND
          const ShopBackground(),

          // TOP HEADER
          Positioned(
            top: ResponsiveUtils.height(context, 10),
            left: ResponsiveUtils.width(context, 18),
            right: ResponsiveUtils.width(context, 18),
            height: ResponsiveUtils.height(context, 48),
            child: ShopHeader(
              coinAmount: _formatAmount(_coins),
              gemAmount: _formatAmount(_gems),
              onHomePressed: () => Navigator.of(context).pop(),
            ),
          ),

          // MAIN CONTENT (LEFT HERO GRID + RIGHT HERO DETAIL PANEL)
          Positioned(
            top: ResponsiveUtils.height(context, 66),
            bottom: ResponsiveUtils.height(context, 12),
            left: ResponsiveUtils.width(context, 18),
            right: ResponsiveUtils.width(context, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // LEFT SIDE: FILTER TABS + HERO GRID + BACK BUTTON
                SizedBox(
                  width: ResponsiveUtils.width(context, 365),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ShopFilterTabs(
                        selectedFilter: _selectedFilter,
                        onFilterSelected: _onFilterChanged,
                      ),
                      SizedBox(height: ResponsiveUtils.height(context, 5)),
                      Expanded(
                        child: ShopHeroGrid(
                          heroes: visibleHeroes,
                          selectedHeroId: activeHero.id,
                          onHeroSelected: (hero) {
                            setState(() => _selectedHeroId = hero.id);
                          },
                        ),
                      ),
                      SizedBox(height: ResponsiveUtils.height(context, 6)),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: ResponsiveUtils.width(context, 95),
                          height: ResponsiveUtils.height(context, 36),
                          child: const AppBackButton(),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(width: ResponsiveUtils.width(context, 14)),

                // RIGHT SIDE: SELECTED HERO DETAIL PANEL
                Expanded(
                  child: ShopHeroDetailPanel(
                    hero: activeHero,
                    isEquipped: _equippedHeroId == activeHero.id,
                    onActionPressed: () => _onHeroActionPressed(activeHero),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
