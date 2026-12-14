import 'package:battlelingual/core/components/app_center_toast.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/format_utils.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/achievements/controller/achievements_controller.dart';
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
  late final AchievementsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AchievementsController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _claimAchievement(AchievementItem target) async {
    if (!target.canClaim) return;
    final res = await _controller.claimSingle(target);
    if (!mounted) return;
    if (res.success) {
      AudioService.instance.playVictory();
    }
    _showFeedback(
      res.message,
      tone: res.success ? AppNoticeTone.success : AppNoticeTone.error,
    );
  }

  Future<void> _claimAll() async {
    final res = await _controller.claimAll();
    if (!mounted) return;
    if (res.success) {
      AudioService.instance.playVictory();
    }
    _showFeedback(
      res.message,
      tone: res.success ? AppNoticeTone.success : AppNoticeTone.error,
    );
  }

  void _showFeedback(
    String message, {
    AppNoticeTone tone = AppNoticeTone.success,
  }) {
    showCenterNoticeModal(
      context,
      message: message,
      tone: tone,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              const AchievementsBackground(),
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
                        child: AchievementsHeader(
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
                              flex: 28,
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    AchievementsSummaryPanel(
                                      completedCount:
                                          _controller.completedCount,
                                      totalCount:
                                          _controller.achievements.length,
                                      claimableCount:
                                          _controller.claimableCount,
                                      allClaimed:
                                          _controller.achievements.isNotEmpty &&
                                              _controller.claimedCount ==
                                                  _controller
                                                      .achievements.length,
                                      onClaimAllPressed: _claimAll,
                                    ),
                                    SizedBox(
                                      height: ResponsiveUtils.height(context, 8),
                                    ),
                                    AchievementsFilterTabs(
                                      selectedCategory:
                                          _controller.selectedCategory,
                                      onCategorySelected:
                                          _controller.selectCategory,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 12)),
                            Expanded(
                              flex: 72,
                              child: AchievementsList(
                                achievements: _controller.filteredAchievements,
                                onClaimPressed: _claimAchievement,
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
