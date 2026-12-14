import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:flutter/foundation.dart';

/// Manages Hero Shop filtering, hero selection, equipping, and gem unlocks.
class ShopController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;

  HeroShopFilter _selectedFilter = HeroShopFilter.all;
  late String _selectedHeroId;

  ShopController() {
    final heroes = _state.shopHeroes;
    _selectedHeroId = heroes
        .firstWhere(
          (hero) => !hero.isOwned,
          orElse: () => heroes.first,
        )
        .id;
    _state.addListener(_onGameStateChanged);
  }

  HeroShopFilter get selectedFilter => _selectedFilter;
  List<HeroShopItem> get heroes => _state.shopHeroes;
  int get coins => _state.coins;
  int get gems => _state.gems;
  String get equippedHeroId => _state.equippedHeroId;

  List<HeroShopItem> get filteredHeroes {
    switch (_selectedFilter) {
      case HeroShopFilter.all:
        return heroes;
      case HeroShopFilter.available:
        return heroes.where((hero) => !hero.isOwned).toList();
      case HeroShopFilter.owned:
        return heroes.where((hero) => hero.isOwned).toList();
    }
  }

  HeroShopItem get selectedHero {
    final visible = filteredHeroes;
    if (visible.isNotEmpty) {
      return visible.firstWhere(
        (hero) => hero.id == _selectedHeroId,
        orElse: () => visible.first,
      );
    }
    return heroes.firstWhere(
      (hero) => hero.id == _selectedHeroId,
      orElse: () => heroes.first,
    );
  }

  void _onGameStateChanged() {
    notifyListeners();
  }

  void selectFilter(HeroShopFilter filter) {
    _selectedFilter = filter;
    final visible = filteredHeroes;
    if (visible.isNotEmpty && !visible.any((h) => h.id == _selectedHeroId)) {
      _selectedHeroId = visible.first.id;
    }
    notifyListeners();
  }

  void selectHero(String heroId) {
    _selectedHeroId = heroId;
    notifyListeners();
  }

  Future<ActionResult?> activateHero(HeroShopItem hero) async {
    if (hero.isOwned) {
      if (equippedHeroId == hero.id) return null;
      await _state.equipHero(hero.id);
      return ActionResult(success: true, message: '${hero.name} selected!');
    }
    return _state.unlockHero(hero.id);
  }

  @override
  void dispose() {
    _state.removeListener(_onGameStateChanged);
    super.dispose();
  }
}
