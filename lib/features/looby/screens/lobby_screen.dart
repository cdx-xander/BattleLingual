import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_center_toast.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/format_utils.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/screens/topic_selection_screen.dart';
import 'package:battlelingual/features/looby/controller/lobby_controller.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/widgets/first_enter_welcome_modal.dart';
import 'package:battlelingual/features/looby/widgets/lobby_background.dart';
import 'package:battlelingual/features/looby/widgets/player_profile_modal.dart';
import 'package:battlelingual/features/settings/widgets/settings_modal.dart';
import 'package:battlelingual/features/tutorial/controller/tutorial_controller.dart';
import 'package:battlelingual/features/tutorial/widgets/interactive_tutorial_modal.dart';
import 'package:battlelingual/features/upgrade/models/upgrade_result.dart';
import 'package:battlelingual/features/upgrade/screens/upgrade_screen.dart';
import 'package:flutter/material.dart';

import '../widgets/lobby_buttons.dart';
import '../widgets/lobby_character_stats.dart';
import '../widgets/lobby_currency_section.dart';
import '../widgets/lobby_player_profile.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final GameStateService _state = GameStateService.instance;
  late final LobbyController _controller;

  final GlobalKey _profileTourKey = GlobalKey();
  final GlobalKey _libraryTourKey = GlobalKey();
  final GlobalKey _playTourKey = GlobalKey();

  bool _precached = false;
  bool _welcomeModalOpen = false;
  bool _tourAutoStarted = false;
  bool _conflictModalOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = LobbyController();
    _state.addListener(_onStateChanged);
    AudioService.instance.startLobbyMusic();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingDialogs();
    });
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    _checkPendingDialogs();
  }

  Future<void> _checkPendingDialogs() async {
    if (!mounted) return;

    if (_state.activeConflictDeviceName != null && !_conflictModalOpen) {
      _conflictModalOpen = true;
      await _showLiveConflictDialog(_state.activeConflictDeviceName!);
      _conflictModalOpen = false;
      return;
    }

    if (_state.isSignedIn && !_state.onboardingClaimed && !_welcomeModalOpen) {
      _welcomeModalOpen = true;
      await showFirstEnterWelcomeModal(context);
      _welcomeModalOpen = false;
      if (!mounted) return;
    }

    if (_state.isSignedIn &&
        _state.onboardingClaimed &&
        !_state.tutorialCompleted &&
        !_tourAutoStarted &&
        !_welcomeModalOpen &&
        !TutorialController.instance.isActive) {
      _tourAutoStarted = true;
      TutorialController.instance.startLobbyTour(markCompletedOnClose: true);
    }
  }

  Future<void> _showLiveConflictDialog(String deviceName) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: ResponsiveUtils.width(ctx, 430),
            ),
            child: AppPaintedPanel(
              padding: ResponsiveUtils.paddingAll(ctx, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.accentAmber,
                      ),
                      SizedBox(width: ResponsiveUtils.width(ctx, 8)),
                      Expanded(
                        child: AppText(
                          text: 'Signed In Elsewhere',
                          fontSize: ResponsiveUtils.fontSize(ctx, 15),
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentGold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: ResponsiveUtils.height(ctx, 8)),
                  AppText(
                    text:
                        '$deviceName started playing on this account. To prevent two devices from corrupting your progress, play has been paused here.',
                    fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  SizedBox(height: ResponsiveUtils.height(ctx, 12)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppPaintedButton(
                        height: ResponsiveUtils.height(ctx, 36),
                        width: ResponsiveUtils.width(ctx, 110),
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await _state.signOut();
                          if (!mounted) return;
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            AppRoutes.signIn,
                            (_) => false,
                          );
                        },
                        child: AppText(
                          text: 'Sign Out',
                          fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: ResponsiveUtils.width(ctx, 8)),
                      AppPaintedButton(
                        height: ResponsiveUtils.height(ctx, 36),
                        width: ResponsiveUtils.width(ctx, 165),
                        backgroundColors: AppColors.paintedGoldBackgroundColor,
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await _state.takeOverActiveSession();
                        },
                        child: AppText(
                          text: 'Keep Playing Here',
                          fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                          fontWeight: FontWeight.bold,
                          color: AppColors.textOnParchment,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    for (final hero in _controller.heroes) {
      precacheImage(AssetImage(hero.gifPath), context);
    }
  }

  void _showLockedHeroPrompt(LobbyHero hero) {
    showCenterNoticeModal(
      context,
      message:
          '${hero.name} is locked! Unlock ${hero.name} in the Hero Shop first.',
      tone: AppNoticeTone.warning,
    );
  }

  Future<void> _openUpgradeScreen() async {
    final currentHero = _controller.selectedHero;
    if (!_controller.isSelectedHeroUnlocked) {
      _showLockedHeroPrompt(currentHero);
      return;
    }

    final result = await Navigator.push<UpgradeResult>(
      context,
      MaterialPageRoute(
        builder: (_) => UpgradeScreen(
          initialHero: currentHero,
          initialCoins: _state.coins,
          gems: _state.gems,
        ),
      ),
    );
    if (!mounted || result == null) return;
    _controller.applyUpgradeResult(result.hero);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: ListenableBuilder(
        listenable: Listenable.merge([_controller, _state]),
        builder: (context, _) {
          final currentHero = _controller.selectedHero;
          final isUnlocked = _controller.isSelectedHeroUnlocked;

          return Stack(
            fit: StackFit.expand,
            children: [
              const LobbyBackground(),
              Positioned(
                top: screenHeight * 0.24,
                bottom: screenHeight * 0.14,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      width: screenHeight * 0.56,
                      height: screenHeight * 0.56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            (isUnlocked
                                    ? AppColors.accentGold
                                    : AppColors.accentAmber)
                                .withValues(alpha: 0.16),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: screenHeight * 0.20,
                bottom: screenHeight * 0.10,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: isUnlocked ? 1.0 : 0.62,
                    child: Image.asset(
                      currentHero.gifPath,
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
              if (!isUnlocked)
                Positioned(
                  bottom: screenHeight * 0.16,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRoutes.shop),
                      child: AppPaintedPanel(
                        cornerLength: ResponsiveUtils.scale(context, 8),
                        borderWidth: 1.6,
                        padding: ResponsiveUtils.paddingSymmetric(
                          context,
                          horizontal: 14,
                          vertical: 5,
                        ),
                        borderColors: const [
                          AppColors.buttonGoldMid,
                          AppColors.buttonGoldLight,
                        ],
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lock_rounded,
                              color: AppColors.accentGold,
                              size: 15,
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 6)),
                            AppText(
                              text:
                                  'Locked • Unlock in Shop (${_controller.selectedHeroUnlockPrice} Gems)',
                              fontSize: ResponsiveUtils.fontSize(context, 10.5),
                              fontWeight: FontWeight.bold,
                              color: AppColors.buttonGoldLight,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: ResponsiveUtils.height(context, 14),
                left: ResponsiveUtils.width(context, 16),
                width: ResponsiveUtils.width(context, 226),
                height: ResponsiveUtils.height(context, 66),
                child: LobbyPlayerProfile(
                  key: _profileTourKey,
                  username: _state.username,
                  currentExp: _state.exp.toDouble(),
                  maxExp: _state.maxExp.toDouble(),
                  level: _state.level,
                  profileImage: AssetPaths.profileImage,
                  avatarBytes: _state.avatarBytes,
                  avatarPath: _state.profile?.avatarPath,
                  unreadNotifications: _state.unreadNotificationCount,
                  isOnline: _state.isSignedIn ? _state.isOnline : null,
                  onTap: () => showPlayerProfileModal(context),
                ),
              ),
              Positioned(
                top: ResponsiveUtils.height(context, 18),
                left: ResponsiveUtils.width(context, 250),
                child: Tooltip(
                  message: 'How to Learn & Play',
                  child: AppPaintedButton(
                    key: const ValueKey('lobby_tutorial_button'),
                    height: ResponsiveUtils.height(context, 32),
                    cornerLength: ResponsiveUtils.scale(context, 8),
                    borderWidth: 1.8,
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 10,
                      vertical: 2,
                    ),
                    onPressed: () => TutorialController.instance.startLobbyTour(
                      markCompletedOnClose: false,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.accentGold,
                          size: ResponsiveUtils.scale(context, 15),
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 4)),
                        AppText(
                          text: 'Guide',
                          fontSize: ResponsiveUtils.fontSize(context, 10.5),
                          fontWeight: FontWeight.bold,
                          color: AppColors.buttonGoldLight,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: ResponsiveUtils.height(context, 92),
                bottom: ResponsiveUtils.height(context, 86),
                left: ResponsiveUtils.width(context, 20),
                width: ResponsiveUtils.width(context, 174),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: ResponsiveUtils.height(context, 178),
                    ),
                    child: LobbyCharacterStats(
                      characterName: currentHero.name,
                      level: currentHero.level,
                      currentAttack: currentHero.attack,
                      currentDefense: currentHero.defense,
                      currentHealth: currentHero.health,
                      maxAttack: currentHero.maxAttack,
                      maxDefense: currentHero.maxDefense,
                      maxHealth: currentHero.maxHealth,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: ResponsiveUtils.height(context, 13),
                right: ResponsiveUtils.width(context, 64),
                height: ResponsiveUtils.height(context, 44),
                child: LobbyCurrencySection(
                  coinAmount: formatCurrencyAmount(_state.coins),
                  gemAmount: formatCurrencyAmount(_state.gems),
                ),
              ),
              LobbyButtons(
                libraryButtonKey: _libraryTourKey,
                playButtonKey: _playTourKey,
                onSettingsPressed: () => showSettingsModal(context),
                onShopPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.shop),
                onAchievementsPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.achievements),
                onLibraryPressed: () {
                  TutorialController.instance.advanceFromStep(
                    TutorialTourStep.lobbyLibrary,
                    next: TutorialTourStep.libraryListen,
                  );
                  Navigator.pushNamed(context, AppRoutes.library);
                },
                onUpgradePressed: _openUpgradeScreen,
                onPlayPressed: () {
                  if (!isUnlocked) {
                    _showLockedHeroPrompt(currentHero);
                    return;
                  }
                  TutorialController.instance.advanceFromStep(
                    TutorialTourStep.lobbyPlay,
                    next: TutorialTourStep.topicSelect,
                  );
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TopicSelectionScreen(hero: currentHero),
                    ),
                  );
                },
                onLeftPressed: () => _controller.selectHeroByOffset(-1),
                onRightPressed: () => _controller.selectHeroByOffset(1),
              ),
              GuidedTourLayer(
                targets: [
                  TourTargetSpec(
                    step: TutorialTourStep.lobbyProfile,
                    targetKey: _profileTourKey,
                    icon: Icons.account_circle_rounded,
                    title: 'Your Profile & Cloud Save',
                    message:
                        'Tap your profile anytime to edit your name/photo, turn on auto-sync, or check cloud backup logs.',
                    nextButtonLabel: 'Next →',
                    onNextPressed: () =>
                        TutorialController.instance.goToStep(
                      TutorialTourStep.lobbyLibrary,
                    ),
                  ),
                  TourTargetSpec(
                    step: TutorialTourStep.lobbyLibrary,
                    targetKey: _libraryTourKey,
                    icon: Icons.menu_book_rounded,
                    accentColor: AppColors.highlightCyan,
                    title: 'Explore the Spanish Library',
                    message:
                        'Learn new Spanish words & hear them spoken before battle. Tap the glowing Library button below!',
                    tapPrompt: 'Tap Library!',
                    nextButtonLabel: 'Next →',
                    onNextPressed: () =>
                        TutorialController.instance.goToStep(
                      TutorialTourStep.lobbyPlay,
                    ),
                  ),
                  TourTargetSpec(
                    step: TutorialTourStep.lobbyPlay,
                    targetKey: _playTourKey,
                    icon: Icons.sports_esports_rounded,
                    title: 'Ready for Battle!',
                    message:
                        'Spend Coins in Upgrade and Gems in Shop to unlock heroes. Now tap PLAY to pick a Spanish topic!',
                    tapPrompt: 'Tap Play!',
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
