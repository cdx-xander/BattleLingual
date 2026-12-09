import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/achievements/models/achievement_item.dart';
import 'package:battlelingual/features/achievements/widgets/achievements_background.dart';
import 'package:battlelingual/features/achievements/widgets/achievements_filter_tabs.dart';
import 'package:battlelingual/features/achievements/widgets/achievements_header.dart';
import 'package:battlelingual/features/achievements/widgets/achievements_list.dart';
import 'package:battlelingual/features/achievements/widgets/achievements_summary_panel.dart';
import 'package:flutter/material.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final GameStateService _state = GameStateService.instance;
  AchievementCategory _selectedCategory = AchievementCategory.all;

  @override
  void initState() {
    super.initState();
    _state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  List<AchievementItem> get _achievements => _state.achievements;
  int get _coins => _state.coins;
  int get _gems => _state.gems;

  List<AchievementItem> get _filteredAchievements {
    if (_selectedCategory == AchievementCategory.all) {
      return _achievements;
    }
    return _achievements
        .where((item) => item.category == _selectedCategory)
        .toList();
  }

  int get _completedCount =>
      _achievements.where((item) => item.isCompleted).length;

  int get _claimableCount =>
      _achievements.where((item) => item.canClaim).length;

  Future<void> _claimAchievement(AchievementItem target) async {
    if (!target.canClaim) return;
    final res = await _state.claimAchievement(target.id);
    if (!mounted) return;
    _showFeedback(res.message, backgroundColor: res.success ? AppColors.success : AppColors.error);
  }

  Future<void> _claimAll() async {
    final res = await _state.claimAllAchievements();
    if (!mounted) return;
    _showFeedback(res.message, backgroundColor: res.success ? AppColors.success : AppColors.error);
  }

  void _showFeedback(String message, {Color backgroundColor = AppColors.success}) {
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
    final visibleAchievements = _filteredAchievements;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // BACKGROUND
          const AchievementsBackground(),

          // TOP HEADER
          Positioned(
            top: ResponsiveUtils.height(context, 10),
            left: ResponsiveUtils.width(context, 18),
            right: ResponsiveUtils.width(context, 18),
            height: ResponsiveUtils.height(context, 48),
            child: AchievementsHeader(
              coinAmount: _formatAmount(_coins),
              gemAmount: _formatAmount(_gems),
            ),
          ),

          // MAIN CONTENT (LEFT SUMMARY & FILTERS + RIGHT ACHIEVEMENTS LIST)
          Positioned(
            top: ResponsiveUtils.height(context, 66),
            bottom: ResponsiveUtils.height(context, 12),
            left: ResponsiveUtils.width(context, 18),
            right: ResponsiveUtils.width(context, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // LEFT SIDEBAR
                SizedBox(
                  width: ResponsiveUtils.width(context, 235),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AchievementsSummaryPanel(
                          completedCount: _completedCount,
                          totalCount: _achievements.length,
                          claimableCount: _claimableCount,
                          onClaimAllPressed: _claimAll,
                        ),
                        SizedBox(
                          height: ResponsiveUtils.height(context, 8),
                        ),
                        AchievementsFilterTabs(
                          selectedCategory: _selectedCategory,
                          onCategorySelected: (category) {
                            setState(() => _selectedCategory = category);
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(width: ResponsiveUtils.width(context, 14)),

                // RIGHT ACHIEVEMENTS LIST
                Expanded(
                  child: AchievementsList(
                    achievements: visibleAchievements,
                    onClaimPressed: _claimAchievement,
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
