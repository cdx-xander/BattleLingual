import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/format_utils.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:flutter/foundation.dart';

/// Manages the selected Lobby hero, hero carousel navigation, and state sync.
class LobbyController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;

  late List<LobbyHero> _heroes;
  int _currentHeroIndex = 0;

  LobbyController() {
    _heroes = _state.lobbyHeroes;
    _syncIndexToEquipped();
    _state.addListener(_onGameStateChanged);
  }

  List<LobbyHero> get heroes => _heroes;
  int get currentHeroIndex => _currentHeroIndex;
  LobbyHero get selectedHero => _heroes[_currentHeroIndex];
  bool get isSelectedHeroUnlocked => _state.isHeroUnlocked(selectedHero.id);

  String get selectedHeroUnlockPrice {
    final price = defaultHeroShopItems
        .firstWhere(
          (item) => item.id == selectedHero.id,
          orElse: () => defaultHeroShopItems.first,
        )
        .price;
    return formatCurrencyAmount(price);
  }

  void _syncIndexToEquipped() {
    final equippedIndex = _heroes.indexWhere(
      (h) => h.id == _state.equippedHeroId,
    );
    if (equippedIndex >= 0) {
      _currentHeroIndex = equippedIndex;
    }
  }

  void _onGameStateChanged() {
    _heroes = _state.lobbyHeroes;
    _syncIndexToEquipped();
    notifyListeners();
  }

  void selectHeroByOffset(int offset) {
    final nextIndex =
        (_currentHeroIndex + offset + _heroes.length) % _heroes.length;
    _currentHeroIndex = nextIndex;
    final candidate = _heroes[nextIndex];
    if (_state.isHeroUnlocked(candidate.id)) {
      _state.equipHero(candidate.id);
    }
    notifyListeners();
  }

  void applyUpgradeResult(LobbyHero updatedHero) {
    final idx = _heroes.indexWhere((h) => h.id == updatedHero.id);
    if (idx != -1) {
      final copy = List<LobbyHero>.from(_heroes);
      copy[idx] = updatedHero;
      _heroes = copy;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _state.removeListener(_onGameStateChanged);
    super.dispose();
  }
}
