import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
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
  final GameStateService _state = GameStateService.instance;
  HeroShopFilter _selectedFilter = HeroShopFilter.all;
  late String _selectedHeroId;

  @override
  void initState() {
    super.initState();
    _state.addListener(_onStateChanged);
    final heroes = _state.shopHeroes;
    _selectedHeroId = heroes
        .firstWhere(
          (hero) => !hero.isOwned,
          orElse: () => heroes.first,
        )
        .id;
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  List<HeroShopItem> get _heroes => _state.shopHeroes;
  int get _coins => _state.coins;
  int get _gems => _state.gems;
  String get _equippedHeroId => _state.equippedHeroId;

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

  Future<void> _onHeroActionPressed(HeroShopItem hero) async {
    if (hero.isOwned) {
      if (_equippedHeroId == hero.id) return;
      await _state.equipHero(hero.id);
      if (!mounted) return;
      _showFeedback('${hero.name} selected!', AppColors.success);
      return;
    }

    final result = await _state.unlockHero(hero.id);
    if (!mounted) return;
    _showFeedback(
      result.message,
      result.success ? AppColors.success : AppColors.error,
    );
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
