import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:flutter/material.dart';

/// Filter categories for the Achievements screen.
enum AchievementCategory {
  all,
  combat,
  vocabulary,
  collection,
}

extension AchievementCategoryInfo on AchievementCategory {
  String get label {
    switch (this) {
      case AchievementCategory.all:
        return 'All Achievements';
      case AchievementCategory.combat:
        return 'Combat';
      case AchievementCategory.vocabulary:
        return 'Vocabulary';
      case AchievementCategory.collection:
        return 'Heroes';
    }
  }

  String get shortLabel {
    switch (this) {
      case AchievementCategory.all:
        return 'ALL';
      case AchievementCategory.combat:
        return 'COMBAT';
      case AchievementCategory.vocabulary:
        return 'WORDS';
      case AchievementCategory.collection:
        return 'HEROES';
    }
  }

  IconData get icon {
    switch (this) {
      case AchievementCategory.all:
        return Icons.emoji_events_rounded;
      case AchievementCategory.combat:
        return Icons.sports_mma_rounded;
      case AchievementCategory.vocabulary:
        return Icons.menu_book_rounded;
      case AchievementCategory.collection:
        return Icons.groups_rounded;
    }
  }

  Color get accentColor {
    switch (this) {
      case AchievementCategory.all:
        return AppColors.accentGold;
      case AchievementCategory.combat:
        return AppColors.error;
      case AchievementCategory.vocabulary:
        return AppColors.highlightCyan;
      case AchievementCategory.collection:
        return AppColors.highlightMagenta;
    }
  }
}

/// Currency type granted when claiming an achievement reward.
enum AchievementRewardType {
  coins,
  gems,
}

/// Immutable achievement entry used with default raw data.
class AchievementItem {
  final String id;
  final String title;
  final String description;
  final AchievementCategory category;
  final IconData icon;
  final int currentProgress;
  final int targetProgress;
  final AchievementRewardType rewardType;
  final int rewardAmount;
  final bool isClaimed;

  const AchievementItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.currentProgress,
    required this.targetProgress,
    required this.rewardType,
    required this.rewardAmount,
    this.isClaimed = false,
  });

  bool get isCompleted => currentProgress >= targetProgress;

  bool get canClaim => isCompleted && !isClaimed;

  double get progressRatio {
    if (targetProgress <= 0) return 0.0;
    return (currentProgress / targetProgress).clamp(0.0, 1.0);
  }

  AchievementItem copyWith({int? currentProgress, bool? isClaimed}) {
    return AchievementItem(
      id: id,
      title: title,
      description: description,
      category: category,
      icon: icon,
      currentProgress: currentProgress ?? this.currentProgress,
      targetProgress: targetProgress,
      rewardType: rewardType,
      rewardAmount: rewardAmount,
      isClaimed: isClaimed ?? this.isClaimed,
    );
  }
}

/// Default raw achievement entries for the Achievements screen.
const List<AchievementItem> defaultAchievements = [
  AchievementItem(
    id: 'first_blood',
    title: 'First Victory',
    description: 'Win your very first battle in the arena.',
    category: AchievementCategory.combat,
    icon: Icons.military_tech_rounded,
    currentProgress: 0,
    targetProgress: 1,
    rewardType: AchievementRewardType.coins,
    rewardAmount: 500,
    isClaimed: false,
  ),
  AchievementItem(
    id: 'arena_champion',
    title: 'Arena Conqueror',
    description: 'Defeat 25 enemies across language battle stages.',
    category: AchievementCategory.combat,
    icon: Icons.local_fire_department_rounded,
    currentProgress: 0,
    targetProgress: 25,
    rewardType: AchievementRewardType.gems,
    rewardAmount: 100,
    isClaimed: false,
  ),
  AchievementItem(
    id: 'unbroken_shield',
    title: 'Unbroken Guard',
    description: 'Win 10 consecutive battles without defeat.',
    category: AchievementCategory.combat,
    icon: Icons.shield_rounded,
    currentProgress: 0,
    targetProgress: 10,
    rewardType: AchievementRewardType.coins,
    rewardAmount: 1200,
    isClaimed: false,
  ),
  AchievementItem(
    id: 'word_apprentice',
    title: 'Word Apprentice',
    description: 'Master 20 vocabulary words in combat challenges.',
    category: AchievementCategory.vocabulary,
    icon: Icons.auto_stories_rounded,
    currentProgress: 0,
    targetProgress: 20,
    rewardType: AchievementRewardType.gems,
    rewardAmount: 75,
    isClaimed: false,
  ),
  AchievementItem(
    id: 'fluent_scholar',
    title: 'Fluent Scholar',
    description: 'Answer 100 vocabulary prompts accurately.',
    category: AchievementCategory.vocabulary,
    icon: Icons.psychology_rounded,
    currentProgress: 0,
    targetProgress: 100,
    rewardType: AchievementRewardType.coins,
    rewardAmount: 2500,
    isClaimed: false,
  ),
  AchievementItem(
    id: 'combo_linguist',
    title: 'Perfect Streak',
    description: 'Achieve a 15-word accuracy streak in a single run.',
    category: AchievementCategory.vocabulary,
    icon: Icons.bolt_rounded,
    currentProgress: 0,
    targetProgress: 15,
    rewardType: AchievementRewardType.gems,
    rewardAmount: 150,
    isClaimed: false,
  ),
  AchievementItem(
    id: 'hero_recruiter',
    title: 'Hero Recruiter',
    description: 'Unlock 2 heroes in your roster.',
    category: AchievementCategory.collection,
    icon: Icons.person_add_alt_1_rounded,
    currentProgress: 0,
    targetProgress: 2,
    rewardType: AchievementRewardType.coins,
    rewardAmount: 800,
    isClaimed: false,
  ),
  AchievementItem(
    id: 'legend_roster',
    title: 'Guild of Legends',
    description: 'Collect all 3 heroes from the Hero Shop.',
    category: AchievementCategory.collection,
    icon: Icons.workspace_premium_rounded,
    currentProgress: 0,
    targetProgress: 3,
    rewardType: AchievementRewardType.gems,
    rewardAmount: 300,
    isClaimed: false,
  ),
];
