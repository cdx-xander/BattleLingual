import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:flutter/foundation.dart';

/// Manages hero stats and coin-based upgrades for [UpgradeScreen].
class UpgradeController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;
  final LobbyHero initialHero;
  final int initialCoins;
  final int initialGems;

  late LobbyHero _hero;
  late int _coins;
  late int _gems;

  UpgradeController({
    required this.initialHero,
    this.initialCoins = 0,
    this.initialGems = 0,
  }) {
    _syncFromState();
    _state.addListener(_syncFromState);
  }

  LobbyHero get hero => _hero;
  int get coins => _coins;
  int get gems => _gems;

  void _syncFromState() {
    if (_state.isSignedIn) {
      _hero = _state.lobbyHeroes.firstWhere(
        (h) => h.id == initialHero.id,
        orElse: () => _state.equippedHero,
      );
      _coins = _state.coins;
      _gems = _state.gems;
    } else {
      _hero = initialHero;
      _coins = initialCoins;
      _gems = initialGems;
    }
    notifyListeners();
  }

  Future<ActionResult> performUpgrade() async {
    if (_state.isSignedIn) {
      return _state.upgradeHero(_hero.id);
    }

    if (_hero.isMaxLevel) {
      return ActionResult(
        success: false,
        message: '${_hero.name} is already at max level!',
      );
    }

    final cost = _hero.upgradeCost;
    if (_coins < cost) {
      return ActionResult(
        success: false,
        message: 'Not enough coins to upgrade ${_hero.name}.',
      );
    }

    _coins -= cost;
    _hero = _hero.upgraded();
    notifyListeners();
    return ActionResult(
      success: true,
      message: '${_hero.name} upgraded to Lv. ${_hero.level}!',
    );
  }

  @override
  void dispose() {
    _state.removeListener(_syncFromState);
    super.dispose();
  }
}
