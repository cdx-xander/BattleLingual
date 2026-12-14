import 'package:battlelingual/core/components/app_backdrop.dart';
import 'package:battlelingual/core/components/app_back_button.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/models/topic_run_progress.dart';
import 'package:battlelingual/features/gameplay/screens/gameplay_screen.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/tutorial/controller/tutorial_controller.dart';
import 'package:battlelingual/features/tutorial/widgets/interactive_tutorial_modal.dart';
import 'package:flutter/material.dart';

class TopicSelectionScreen extends StatefulWidget {
  final LobbyHero hero;

  TopicSelectionScreen({
    super.key,
    LobbyHero? hero,
  }) : hero = hero ?? defaultLobbyHeroes.first;

  @override
  State<TopicSelectionScreen> createState() => _TopicSelectionScreenState();
}

class _TopicSelectionScreenState extends State<TopicSelectionScreen> {
  final GlobalKey _greetingsTourKey = GlobalKey();

  void _launchBattle(
    BuildContext context,
    LibraryCategory topic, {
    TopicRunProgress? resumeProgress,
  }) {
    TutorialController.instance.advanceFromStep(
      TutorialTourStep.topicSelect,
      next: TutorialTourStep.gameplayMiniMap,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameplayScreen(
          hero: widget.hero,
          topic: topic,
          resumeProgress: resumeProgress,
        ),
      ),
    );
  }

  Future<void> _onTopicSelected(
    BuildContext context,
    LibraryCategory topic,
  ) async {
    final state = GameStateService.instance;
    if (!state.hasSavedRunForTopic(topic)) {
      // Switching to any other topic always starts from Map 1 Beginning.
      await state.clearTopicRunProgress();
      if (context.mounted) {
        _launchBattle(context, topic);
      }
      return;
    }

    final saved = state.savedTopicRun!;
    final mapIdx = saved.mapIndex.clamp(0, battleMapConfigs.length - 1);
    final mapName = battleMapConfigs[mapIdx].displayName;
    final progressDetail = saved.readyForNextMap
        ? 'Next up: Map ${mapIdx + 1} ($mapName)'
        : saved.reachedFlagIndex >= 0
            ? 'Map ${mapIdx + 1} ($mapName) • Flag ${saved.reachedFlagIndex + 1}'
            : 'Map ${mapIdx + 1} ($mapName) • ${saved.defeatedMonsterIds.length} cleared';

    final shouldContinue = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.backgroundDark.withValues(alpha: 0.72),
      builder: (dialogContext) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: ResponsiveUtils.width(dialogContext, 380),
              ),
              child: AppPaintedPanel(
                cornerLength: ResponsiveUtils.scale(dialogContext, 14),
                borderWidth: 2.3,
                padding: ResponsiveUtils.paddingSymmetric(
                  dialogContext,
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: AppText(
                        text: 'RESUME ${topic.label.toUpperCase()}?',
                        fontSize: ResponsiveUtils.fontSize(dialogContext, 14.5),
                        fontWeight: FontWeight.bold,
                        color: AppColors.accentGold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    SizedBox(height: ResponsiveUtils.height(dialogContext, 8)),
                    Container(
                      padding: ResponsiveUtils.paddingSymmetric(
                        dialogContext,
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDark.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.accentGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: AppText(
                        text: progressDetail,
                        textAlign: TextAlign.center,
                        fontSize: ResponsiveUtils.fontSize(dialogContext, 11),
                        color: AppColors.surfaceParchment,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: ResponsiveUtils.height(dialogContext, 12)),
                    Row(
                      children: [
                        Expanded(
                          child: AppPaintedButton(
                            height: ResponsiveUtils.height(dialogContext, 38),
                            cornerLength:
                                ResponsiveUtils.scale(dialogContext, 8),
                            borderWidth: 1.6,
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: Center(
                              child: AppText(
                                text: 'Start from Beginning',
                                fontSize: ResponsiveUtils.fontSize(
                                  dialogContext,
                                  10.5,
                                ),
                                fontWeight: FontWeight.bold,
                                color: AppColors.surfaceParchment,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: ResponsiveUtils.width(dialogContext, 10)),
                        Expanded(
                          child: AppPaintedButton(
                            height: ResponsiveUtils.height(dialogContext, 38),
                            cornerLength:
                                ResponsiveUtils.scale(dialogContext, 8),
                            borderWidth: 2.0,
                            borderColors: const [
                              AppColors.buttonGoldLight,
                              AppColors.accentGold,
                              AppColors.buttonGoldLight,
                            ],
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: Center(
                              child: AppText(
                                text: 'Continue',
                                fontSize: ResponsiveUtils.fontSize(
                                  dialogContext,
                                  11.5,
                                ),
                                fontWeight: FontWeight.bold,
                                color: AppColors.buttonGoldLight,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (shouldContinue == null || !context.mounted) return;
    if (shouldContinue) {
      _launchBattle(context, topic, resumeProgress: saved);
    } else {
      await state.clearTopicRunProgress();
      if (context.mounted) {
        _launchBattle(context, topic);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const categories = LibraryCategory.values;
    final state = GameStateService.instance;
    final hero = widget.hero;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          TutorialController.instance.handleScreenExited(
            screenSteps: const {TutorialTourStep.topicSelect},
            fallbackStep: TutorialTourStep.lobbyPlay,
          );
        }
      },
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const AppBackdrop(
              topAlpha: 0.68,
              midAlpha: 0.56,
              bottomAlpha: 0.78,
            ),
            SafeArea(
              child: Padding(
                padding: ResponsiveUtils.paddingSymmetric(
                  context,
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // TOP HEADER
                    SizedBox(
                      height: ResponsiveUtils.height(context, 48),
                      child: Row(
                        children: [
                          const AppBackButton(),
                          SizedBox(width: ResponsiveUtils.width(context, 14)),
                          AppPaintedPanel(
                            width: ResponsiveUtils.width(context, 235),
                            height: ResponsiveUtils.height(context, 42),
                            cornerLength: ResponsiveUtils.scale(context, 11),
                            borderWidth: 2.2,
                            padding: ResponsiveUtils.paddingSymmetric(
                              context,
                              horizontal: 14,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(
                                  AssetPaths.gameLogo,
                                  height: ResponsiveUtils.height(context, 24),
                                ),
                                SizedBox(
                                  width: ResponsiveUtils.width(context, 8),
                                ),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: AppText(
                                      text: 'SELECT TOPIC',
                                      fontSize: ResponsiveUtils.fontSize(
                                        context,
                                        16.5,
                                      ),
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          AppPaintedPanel(
                            height: ResponsiveUtils.height(context, 38),
                            cornerLength: ResponsiveUtils.scale(context, 10),
                            borderWidth: 1.8,
                            padding: ResponsiveUtils.paddingSymmetric(
                              context,
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shield_rounded,
                                  color: AppColors.accentGold,
                                  size: ResponsiveUtils.scale(context, 15),
                                ),
                                SizedBox(
                                  width: ResponsiveUtils.width(context, 6),
                                ),
                                AppText(
                                  text: '${hero.name}  •  Lv. ${hero.level}',
                                  fontSize:
                                      ResponsiveUtils.fontSize(context, 12),
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accentGold,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: ResponsiveUtils.height(context, 10)),

                    // TOPIC GRID PLAQUE
                    Expanded(
                      child: AppPaintedPanel(
                        cornerLength: ResponsiveUtils.scale(context, 15),
                        borderWidth: 2.4,
                        padding: ResponsiveUtils.paddingAll(context, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: AppText(
                                text:
                                    'Choose a Spanish topic scroll — missed words are scheduled first in battle.',
                                fontSize:
                                    ResponsiveUtils.fontSize(context, 11.5),
                                color: AppColors.surfaceParchment
                                    .withValues(alpha: 0.9),
                              ),
                            ),
                            SizedBox(height: ResponsiveUtils.height(context, 10)),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, gridConstraints) {
                                  final cols =
                                      gridConstraints.maxWidth >= 600 ? 4 : 3;
                                  return GridView.builder(
                                    itemCount: categories.length,
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: cols,
                                      mainAxisSpacing:
                                          ResponsiveUtils.height(context, 10),
                                      crossAxisSpacing:
                                          ResponsiveUtils.width(context, 10),
                                      childAspectRatio: 1.48,
                                    ),
                                    itemBuilder: (context, index) {
                                      final category = categories[index];
                                      final summary =
                                          state.topicMasterySummary(category);
                                      final ratio = summary.total > 0
                                          ? (summary.mastered / summary.total)
                                              .clamp(0.0, 1.0)
                                          : 0.0;

                                      final hasSavedRun =
                                          state.hasSavedRunForTopic(category);
                                      final isGreetings =
                                          category == LibraryCategory.greetings;
                                      return AppPaintedButton(
                                        key: isGreetings
                                            ? _greetingsTourKey
                                            : null,
                                        cornerLength:
                                            ResponsiveUtils.scale(context, 10),
                                        borderWidth: hasSavedRun ? 2.4 : 2.0,
                                        borderColors: hasSavedRun
                                            ? const [
                                                AppColors.buttonGoldLight,
                                                AppColors.accentGold,
                                                AppColors.buttonGoldLight,
                                              ]
                                            : [
                                                category.accentColor,
                                                AppColors.buttonGoldLight,
                                                category.accentColor,
                                              ],
                                        padding: ResponsiveUtils.paddingAll(
                                          context,
                                          9,
                                        ),
                                        onPressed: () => _onTopicSelected(
                                          context,
                                          category,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: EdgeInsets.all(
                                                    ResponsiveUtils.scale(
                                                      context,
                                                      5,
                                                    ),
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: category.accentColor
                                                        .withValues(alpha: 0.18),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      6,
                                                    ),
                                                    border: Border.all(
                                                      color: category.accentColor
                                                          .withValues(alpha: 0.45),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    category.icon,
                                                    color: category.accentColor,
                                                    size: ResponsiveUtils.scale(
                                                      context,
                                                      17,
                                                    ),
                                                  ),
                                                ),
                                                const Spacer(),
                                                if (hasSavedRun)
                                                  Container(
                                                    padding: ResponsiveUtils
                                                        .paddingSymmetric(
                                                      context,
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.accentGold
                                                          .withValues(alpha: 0.22),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        6,
                                                      ),
                                                      border: Border.all(
                                                        color:
                                                            AppColors.accentGold,
                                                        width: 0.9,
                                                      ),
                                                    ),
                                                    child: AppText(
                                                      text: 'IN PROGRESS',
                                                      fontSize: ResponsiveUtils
                                                          .fontSize(
                                                        context,
                                                        8,
                                                      ),
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          AppColors.accentGold,
                                                    ),
                                                  )
                                                else if (summary.due > 0)
                                                  Container(
                                                    padding: ResponsiveUtils
                                                        .paddingSymmetric(
                                                      context,
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors
                                                          .accentAmber
                                                          .withValues(alpha: 0.2),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        6,
                                                      ),
                                                      border: Border.all(
                                                        color: AppColors
                                                            .accentAmber
                                                            .withValues(
                                                          alpha: 0.65,
                                                        ),
                                                        width: 0.9,
                                                      ),
                                                    ),
                                                    child: AppText(
                                                      text:
                                                          '${summary.due} due',
                                                      fontSize: ResponsiveUtils
                                                          .fontSize(
                                                        context,
                                                        8.5,
                                                      ),
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          AppColors.accentGold,
                                                    ),
                                                  )
                                                else
                                                  AppText(
                                                    text:
                                                        '${summary.total} words',
                                                    fontSize:
                                                        ResponsiveUtils.fontSize(
                                                      context,
                                                      9,
                                                    ),
                                                    color: AppColors.textMuted,
                                                  ),
                                              ],
                                            ),
                                            const Spacer(),
                                            FittedBox(
                                              alignment: Alignment.centerLeft,
                                              fit: BoxFit.scaleDown,
                                              child: AppText(
                                                text: category.label,
                                                fontSize:
                                                    ResponsiveUtils.fontSize(
                                                  context,
                                                  13.5,
                                                ),
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            AppText(
                                              text: category.spanishTitle,
                                              fontSize:
                                                  ResponsiveUtils.fontSize(
                                                context,
                                                9.5,
                                              ),
                                              color: AppColors.accentGold,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            SizedBox(
                                              height: ResponsiveUtils.height(
                                                context,
                                                4,
                                              ),
                                            ),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: ratio,
                                                minHeight:
                                                    ResponsiveUtils.height(
                                                  context,
                                                  4,
                                                ),
                                                backgroundColor:
                                                    AppColors.statsBg,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                        Color>(
                                                  category.accentColor,
                                                ),
                                              ),
                                            ),
                                            SizedBox(
                                              height: ResponsiveUtils.height(
                                                context,
                                                2,
                                              ),
                                            ),
                                            AppText(
                                              text:
                                                  '${summary.mastered}/${summary.total} mastered',
                                              fontSize:
                                                  ResponsiveUtils.fontSize(
                                                context,
                                                8.5,
                                              ),
                                              color: AppColors.textMuted,
                                              maxLines: 1,
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            GuidedTourLayer(
              targets: [
                TourTargetSpec(
                  step: TutorialTourStep.topicSelect,
                  targetKey: _greetingsTourKey,
                  icon: Icons.waving_hand_rounded,
                  accentColor: AppColors.highlightCyan,
                  title: 'Pick Your First Topic',
                  message:
                      'Each topic trains a set of Spanish words in battle. Tap Greetings now to enter the real adventure map!',
                  tapPrompt: 'Tap Greetings!',
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
