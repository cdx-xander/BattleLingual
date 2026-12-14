import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/components/topic_icon_badge.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/controller/gameplay_controller.dart';
import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/game/battle_flame_game.dart';
import 'package:battlelingual/features/gameplay/models/topic_run_progress.dart';
import 'package:battlelingual/features/gameplay/widgets/gameplay_controls.dart';
import 'package:battlelingual/features/gameplay/widgets/gameplay_end_overlay.dart';
import 'package:battlelingual/features/gameplay/widgets/gameplay_mini_map.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/screens/library_screen.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/settings/widgets/settings_modal.dart';
import 'package:battlelingual/features/tutorial/controller/tutorial_controller.dart';
import 'package:battlelingual/features/tutorial/widgets/interactive_tutorial_modal.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class GameplayScreen extends StatefulWidget {
  final LobbyHero hero;
  final LibraryCategory topic;
  final String? topicId;
  final BattleMapConfig? fixedMap;
  final TopicRunProgress? resumeProgress;

  GameplayScreen({
    super.key,
    LobbyHero? hero,
    this.topic = LibraryCategory.greetings,
    this.topicId,
    this.fixedMap,
    this.resumeProgress,
  }) : hero = hero ?? defaultLobbyHeroes.first;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  final FocusNode _focusNode = FocusNode();
  final GlobalKey _miniMapTourKey = GlobalKey();
  final GlobalKey _joystickTourKey = GlobalKey();
  final GlobalKey _optionsTourKey = GlobalKey();
  late final GameplayController _controller;
  late final BattleFlameGame _game;

  @override
  void initState() {
    super.initState();
    _controller = GameplayController(
      hero: widget.hero,
      topic: widget.topic,
      topicId: widget.topicId,
      fixedMap: widget.fixedMap,
      resumeProgress: widget.resumeProgress,
    );
    _controller.addListener(_onGameplayTourStateChanged);
    _game = BattleFlameGame(controller: _controller);
    _controller.startBattle();
  }

  void _onGameplayTourStateChanged() {
    if (!mounted) return;
    if (TutorialController.instance.currentStep ==
            TutorialTourStep.gameplayMove &&
        _controller.activeMonster != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        TutorialController.instance.advanceFromStep(
          TutorialTourStep.gameplayMove,
          next: TutorialTourStep.gameplayQuiz,
        );
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onGameplayTourStateChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _endGameplayTourOnExit() {
    TutorialController.instance.handleScreenExited(
      screenSteps: const {
        TutorialTourStep.gameplayMiniMap,
        TutorialTourStep.gameplayMove,
        TutorialTourStep.gameplayQuiz,
      },
      fallbackStep: null,
    );
  }

  Future<void> _openInGameSettings() async {
    _controller.pauseBattle();
    await showSettingsModal(
      context,
      inGame: true,
      mapName: _controller.map?.config.displayName ?? 'Unknown Map',
      topicName: _controller.resolvedTopic.label,
      topicSpanishTitle: _controller.resolvedTopic.spanishTitle,
      monstersDefeated: _controller.defeatedCount,
      totalMonsters: _controller.monsters.length,
      coinsEarned: _controller.coinsEarned,
      gemsEarned: _controller.gemsEarned,
      expEarned: _controller.expEarned,
      totalSessionReward: _controller.totalSessionReward,
      totalSessionGems: _controller.totalSessionGems,
      totalSessionExp: _controller.totalSessionExp,
      onRestartPressed: _controller.startBattle,
      onLobbyPressed: () {
        _endGameplayTourOnExit();
        _controller.saveRunSnapshot();
        Navigator.of(context).popUntil(
          (route) => route.isFirst || route.settings.name == AppRoutes.lobby,
        );
      },
    );
    if (mounted) {
      _controller.resumeBattle();
    }
  }

  void _openTopicInLibrary() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LibraryScreen(
          initialCategory: widget.topic,
          initialTopicId: _controller.effectiveTopicId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _endGameplayTourOnExit();
      },
      child: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _controller.handleKeyEvent,
        child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            if (_controller.loadError != null) {
              return Container(
                color: AppColors.backgroundDark,
                alignment: Alignment.center,
                child: AppText(
                  text: 'Failed to load map: ${_controller.loadError}',
                ),
              );
            }

            final map = _controller.map;
            if (map == null) {
              return Container(
                color: AppColors.backgroundDark,
                alignment: Alignment.center,
                child: AppPaintedPanel(
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.accentGold,
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 14)),
                      AppText(
                        text:
                            'Preparing ${_controller.resolvedTopic.label} Adventure...',
                        fontSize: ResponsiveUtils.fontSize(context, 14),
                        fontWeight: FontWeight.bold,
                      ),
                    ],
                  ),
                ),
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: (details) =>
                      _game.handleTapAtScreen(details.localPosition),
                  onPanStart: (_) => _game.startCameraPan(),
                  onPanUpdate: (details) =>
                      _game.updateCameraPan(details.delta),
                  onPanEnd: (_) => _game.endCameraPan(),
                  onPanCancel: () => _game.endCameraPan(),
                  child: GameWidget(game: _game),
                ),

                // TOP HUD: Mini-map at top-left, stage pill, monster progress & Settings
                Positioned(
                  top: ResponsiveUtils.height(context, 10),
                  left: ResponsiveUtils.width(context, 12),
                  right: ResponsiveUtils.width(context, 14),
                  child: SafeArea(
                    bottom: false,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeyedSubtree(
                          key: _miniMapTourKey,
                          child: GameplayMiniMap(
                            map: map,
                            monsters: _controller.monsters,
                            checkpoints: _controller.checkpoints,
                            heroX: _controller.heroX,
                            heroY: _controller.heroY,
                            allMonstersDefeated: _controller.allMonstersDefeated,
                          ),
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 10)),
                        AppPaintedPanel(
                          height: ResponsiveUtils.height(context, 36),
                          cornerLength: ResponsiveUtils.scale(context, 10),
                          borderWidth: 1.8,
                          padding: ResponsiveUtils.paddingSymmetric(
                            context,
                            horizontal: 11,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TopicIconBadge(
                                topic: _controller.resolvedTopic,
                                size: ResponsiveUtils.scale(context, 16),
                                fallbackColor:
                                    _controller.resolvedTopic.accentColor,
                                borderRadius: 4,
                              ),
                              SizedBox(width: ResponsiveUtils.width(context, 6)),
                              AppText(
                                text:
                                    '${map.config.displayName}  •  ${_controller.resolvedTopic.label}',
                                fontSize: ResponsiveUtils.fontSize(context, 11),
                                fontWeight: FontWeight.bold,
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        AppPaintedPanel(
                          height: ResponsiveUtils.height(context, 36),
                          cornerLength: ResponsiveUtils.scale(context, 10),
                          borderWidth: 1.8,
                          borderColors: _controller.allMonstersDefeated
                              ? const [
                                  AppColors.buttonGoldLight,
                                  AppColors.buttonGold,
                                  AppColors.buttonGoldLight,
                                ]
                              : null,
                          padding: ResponsiveUtils.paddingSymmetric(
                            context,
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Center(
                            child: AppText(
                              text: _controller.allMonstersDefeated
                                  ? 'Reach the FINISH!'
                                  : 'Monsters: ${_controller.defeatedCount}/${_controller.monsters.length}',
                              fontSize: ResponsiveUtils.fontSize(context, 11),
                              fontWeight: FontWeight.bold,
                              color: _controller.allMonstersDefeated
                                  ? AppColors.accentGold
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 8)),
                        AppImageButton(
                          imagePath: AssetPaths.settingsButton,
                          height: ResponsiveUtils.height(context, 34),
                          onPressed: _openInGameSettings,
                        ),
                      ],
                    ),
                  ),
                ),

                // BOTTOM CONTROLS: JOYSTICK OR 4 WORD OPTIONS
                if (!_controller.isOverlayOpen)
                  GameplayControls(
                    joystickTourKey: _joystickTourKey,
                    optionsPanelTourKey: _optionsTourKey,
                    activeMonster: _controller.activeMonster,
                    selectedOptionIndex: _controller.selectedOptionIndex,
                    lastAnswerCorrect: _controller.lastAnswerCorrect,
                    onDirectionChanged: _controller.setButtonDirection,
                    onOptionSelected: (idx) {
                      TutorialController.instance.completeIfAtStep(
                        TutorialTourStep.gameplayQuiz,
                      );
                      _controller.selectWordOption(idx);
                    },
                    isSpeaking: _controller.activeMonster != null &&
                        _controller.speakingMonsterId ==
                            _controller.activeMonster!.id,
                    onSpeakWord: _controller.activeMonster == null
                        ? null
                        : () => _controller
                            .speakMonsterWord(_controller.activeMonster!),
                  ),

                // LIVE INTERACTIVE BATTLE TOUR OVERLAY
                if (!_controller.isOverlayOpen)
                  GuidedTourLayer(
                    targets: [
                      TourTargetSpec(
                        step: TutorialTourStep.gameplayMiniMap,
                        targetKey: _miniMapTourKey,
                        icon: Icons.map_rounded,
                        accentColor: AppColors.highlightCyan,
                        title: 'Explore Mini-Map & Drag View',
                        message:
                            'See your cyan hero dot, monster dots, and checkpoint flags here. You can drag anywhere on the map to peek ahead!',
                        nextButtonLabel: 'Got It →',
                        onNextPressed: () =>
                            TutorialController.instance.goToStep(
                          TutorialTourStep.gameplayMove,
                        ),
                      ),
                      TourTargetSpec(
                        step: TutorialTourStep.gameplayMove,
                        targetKey: _joystickTourKey,
                        icon: Icons.gamepad_rounded,
                        title: 'Slide the Joystick to Walk',
                        message:
                            'Drag this round joystick toward the road to walk up to the first monster!',
                        tapPrompt: 'Drag Joystick!',
                        nextButtonLabel: 'Next →',
                        onNextPressed: () =>
                            TutorialController.instance.goToStep(
                          TutorialTourStep.gameplayQuiz,
                        ),
                      ),
                      TourTargetSpec(
                        step: TutorialTourStep.gameplayQuiz,
                        targetKey: _optionsTourKey,
                        icon: Icons.question_answer_rounded,
                        accentColor: AppColors.highlightCyan,
                        title: 'Answer & Attack!',
                        message:
                            'Tap the small speaker icon to hear the Spanish word, then tap the matching English meaning to strike!',
                        tapPrompt: 'Pick Answer!',
                        blockOutsideTaps: false,
                        nextButtonLabel: 'Finish Tour',
                        onNextPressed: () =>
                            TutorialController.instance.skipOrFinishTour(),
                      ),
                    ],
                  ),

                // VICTORY / CHECKPOINT / DEFEAT OVERLAY
                if (_controller.isOverlayOpen)
                  GameplayEndOverlay(
                    isVictory: _controller.isVictory,
                    isCheckpointVictory: _controller.isCheckpointReached,
                    checkpointLabel: _controller.activeCheckpoint?.label,
                    nextMapName: _controller.nextMapName,
                    respawnLabel: _controller.currentRespawnLabel,
                    mapName: map.config.displayName,
                    topicName: _controller.resolvedTopic.label,
                    monstersDefeated: _controller.defeatedCount,
                    totalMonsters: _controller.monsters.length,
                    correctAnswers: _controller.correctAnswers,
                    wrongAnswers: _controller.wrongAnswers,
                    coinsEarned: _controller.coinsEarned,
                    gemsEarned: _controller.gemsEarned,
                    expEarned: _controller.expEarned,
                    practicedWords: _controller.practicedWordsSummary,
                    onContinuePressed: _controller.isCheckpointReached
                        ? _controller.continueAfterCheckpoint
                        : _controller.isVictory
                            ? _controller.advanceToNextMap
                            : _controller.continueFromLastFlag,
                    onStudyPressed: _openTopicInLibrary,
                    onRetryPressed: _controller.startBattle,
                    onLobbyPressed: () {
                      _endGameplayTourOnExit();
                      _controller.saveRunSnapshot();
                      Navigator.of(context).popUntil(
                        (route) =>
                            route.isFirst ||
                            route.settings.name == AppRoutes.lobby,
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    ),
    );
  }
}
