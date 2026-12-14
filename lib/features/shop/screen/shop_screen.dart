import 'package:battlelingual/core/components/app_center_toast.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/format_utils.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/shop/controller/shop_controller.dart';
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
  late final ShopController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ShopController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onHeroActionPressed(HeroShopItem hero) async {
    final result = await _controller.activateHero(hero);
    if (!mounted || result == null) return;
    if (result.success) {
      AudioService.instance.playUpgrade();
    }
    showCenterNoticeModal(
      context,
      message: result.message,
      tone: result.success ? AppNoticeTone.success : AppNoticeTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final visibleHeroes = _controller.filteredHeroes;
          final activeHero = _controller.selectedHero;

          return Stack(
            fit: StackFit.expand,
            children: [
              const ShopBackground(),
              SafeArea(
                child: Padding(
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 18,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: ResponsiveUtils.height(context, 48),
                        child: ShopHeader(
                          coinAmount: formatCurrencyAmount(_controller.coins),
                          gemAmount: formatCurrencyAmount(_controller.gems),
                        ),
                      ),
                      SizedBox(height: ResponsiveUtils.height(context, 8)),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 44,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ShopFilterTabs(
                                    selectedFilter: _controller.selectedFilter,
                                    onFilterSelected: _controller.selectFilter,
                                  ),
                                  SizedBox(
                                    height: ResponsiveUtils.height(context, 6),
                                  ),
                                  Expanded(
                                    child: ShopHeroGrid(
                                      heroes: visibleHeroes,
                                      selectedHeroId: activeHero.id,
                                      onHeroSelected: (hero) =>
                                          _controller.selectHero(hero.id),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 12)),
                            Expanded(
                              flex: 56,
                              child: ShopHeroDetailPanel(
                                hero: activeHero,
                                isEquipped:
                                    _controller.equippedHeroId == activeHero.id,
                                onActionPressed: () =>
                                    _onHeroActionPressed(activeHero),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
