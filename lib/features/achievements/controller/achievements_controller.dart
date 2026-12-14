import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/achievements/models/achievement_item.dart';
import 'package:flutter/foundation.dart';

/// Manages Achievements filtering, real-time totals, and reward claims.
class AchievementsController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;
  AchievementCategory _selectedCategory = AchievementCategory.all;

  AchievementsController() {
    _state.addListener(_onGameStateChanged);
  }

  AchievementCategory get selectedCategory => _selectedCategory;
  List<AchievementItem> get achievements => _state.achievements;
  int get coins => _state.coins;
  int get gems => _state.gems;

  List<AchievementItem> get filteredAchievements {
    if (_selectedCategory == AchievementCategory.all) {
      return achievements;
    }
    return achievements
        .where((item) => item.category == _selectedCategory)
        .toList();
  }

  int get completedCount =>
      achievements.where((item) => item.isCompleted).length;

  int get claimableCount =>
      achievements.where((item) => item.canClaim).length;

  int get claimedCount => achievements.where((item) => item.isClaimed).length;

  void _onGameStateChanged() {
    notifyListeners();
  }

  void selectCategory(AchievementCategory category) {
    _selectedCategory = category;
    notifyListeners();
  }

  Future<ActionResult> claimSingle(AchievementItem target) async {
    return _state.claimAchievement(target.id);
  }

  Future<ActionResult> claimAll() async {
    return _state.claimAllAchievements();
  }

  @override
  void dispose() {
    _state.removeListener(_onGameStateChanged);
    super.dispose();
  }
}
