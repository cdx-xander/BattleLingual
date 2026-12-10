import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/screens/topic_selection_screen.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/widgets/first_enter_welcome_modal.dart';
import 'package:battlelingual/features/looby/widgets/lobby_background.dart';
import 'package:battlelingual/features/looby/widgets/player_profile_modal.dart';
import 'package:battlelingual/features/settings/widgets/settings_modal.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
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
  late List<LobbyHero> _heroes;
  int _currentHeroIndex = 0;
  bool _precached = false;
  bool _welcomeModalOpen = false;
  bool _tutorialModalOpen = false;
  bool _conflictModalOpen = false;

  @override
  void initState() {
    super.initState();
    _heroes = _state.lobbyHeroes;
    final equippedIndex = _heroes.indexWhere(
      (h) => h.id == _state.equippedHeroId,
    );
    if (equippedIndex >= 0) {
      _currentHeroIndex = equippedIndex;
    }
    _state.addListener(_onStateChanged);
    AudioService.instance.startLobbyMusic();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingDialogs();
    });
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {
      _heroes = _state.lobbyHeroes;
    });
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
        !_tutorialModalOpen &&
        !_welcomeModalOpen) {
      _tutorialModalOpen = true;
      await showInteractiveTutorialModal(context, markCompletedOnClose: true);
      _tutorialModalOpen = false;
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
                          fontSize: ResponsiveUtils.fontSize(ctx, 15.5),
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
                        width: ResponsiveUtils.width(ctx, 108),
                        backgroundColors: const [
                          AppColors.error,
                          Color(0xFF7D1119),
                        ],
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await _state.signOut();
                          if (!mounted) return;
                          Navigator.pushNamedAndRemoveUntil(
                            context,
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
    for (final hero in _heroes) {
      precacheImage(AssetImage(hero.gifPath), context);
    }
  }

  void _previousHero() {
    setState(() {
      _currentHeroIndex =
          (_currentHeroIndex - 1 + _heroes.length) % _heroes.length;
    });
    final candidate = _heroes[_currentHeroIndex];
    if (_state.isHeroUnlocked(candidate.id)) {
      _state.equipHero(candidate.id);
    }
  }

  void _nextHero() {
    setState(() {
      _currentHeroIndex = (_currentHeroIndex + 1) % _heroes.length;
    });
    final candidate = _heroes[_currentHeroIndex];
    if (_state.isHeroUnlocked(candidate.id)) {
      _state.equipHero(candidate.id);
    }
  }

  void _showLockedHeroPrompt(LobbyHero hero) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${hero.name} is locked! Unlock ${hero.name} in the Hero Shop first.',
          ),
          backgroundColor: AppColors.accentAmber,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _openUpgradeScreen() async {
    final currentHero = _heroes[_currentHeroIndex];
    if (!_state.isHeroUnlocked(currentHero.id)) {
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
    setState(() {
      _heroes = _state.lobbyHeroes;
    });
  }

  int _shopPriceFor(String heroId) {
    for (final item in defaultHeroShopItems) {
      if (item.id == heroId) return item.price;
    }
    return 0;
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
    final screenHeight = MediaQuery.sizeOf(context).height;
    final currentHero = _heroes[_currentHeroIndex];
    final isUnlocked = _state.isHeroUnlocked(currentHero.id);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // BACKGROUND
          const LobbyBackground(),

          // CENTER HERO GIF (20% top gap, 10% bottom gap)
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

          // LOCKED BADGE FOR UNOWNED HEROES
          if (!isUnlocked)
            Positioned(
              top: ResponsiveUtils.height(context, 78),
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.shop),
                  child: Container(
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDark.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.accentGold,
                        width: 1.6,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          color: AppColors.accentGold,
                          size: 16,
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 6)),
                        AppText(
                          text:
                              'Locked • Unlock in Shop (${_formatAmount(_shopPriceFor(currentHero.id))} Gems)',
                          fontSize: ResponsiveUtils.fontSize(context, 11),
                          fontWeight: FontWeight.bold,
                          color: AppColors.buttonGoldLight,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // CLICKABLE PLAYER PROFILE
          Positioned(
            top: ResponsiveUtils.height(context, 20),
            left: ResponsiveUtils.width(context, 20),
            width: ResponsiveUtils.width(context, 230),
            height: ResponsiveUtils.height(context, 70),
            child: LobbyPlayerProfile(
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

          // BEGINNER GUIDE / TUTORIAL BUTTON
          Positioned(
            top: ResponsiveUtils.height(context, 24),
            left: ResponsiveUtils.width(context, 258),
            child: Tooltip(
              message: 'How to Learn & Play',
              child: AppPaintedButton(
                key: const ValueKey('lobby_tutorial_button'),
                height: ResponsiveUtils.height(context, 34),
                cornerLength: ResponsiveUtils.scale(context, 9),
                borderWidth: ResponsiveUtils.scale(context, 2),
                padding: ResponsiveUtils.paddingSymmetric(
                  context,
                  horizontal: 10,
                  vertical: 2,
                ),
                onPressed: () => showInteractiveTutorialModal(
                  context,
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

          // CHARACTER STATS
          Positioned(
            top: ResponsiveUtils.height(context, 110),
            left: ResponsiveUtils.width(context, 30),
            width: ResponsiveUtils.width(context, 170),
            height: ResponsiveUtils.height(context, 170),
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

          // CURRENCY
          Positioned(
            top: ResponsiveUtils.height(context, 20),
            right: ResponsiveUtils.width(context, 70),
            height: ResponsiveUtils.height(context, 45),
            child: LobbyCurrencySection(
              coinAmount: _formatAmount(_state.coins),
              gemAmount: _formatAmount(_state.gems),
            ),
          ),

          // BUTTONS
          LobbyButtons(
            onSettingsPressed: () {
              showSettingsModal(context);
            },
            onShopPressed: () {
              Navigator.pushNamed(context, AppRoutes.shop);
            },
            onAchievementsPressed: () {
              Navigator.pushNamed(context, AppRoutes.achievements);
            },
            onLibraryPressed: () {
              Navigator.pushNamed(context, AppRoutes.library);
            },
            onUpgradePressed: _openUpgradeScreen,
            onPlayPressed: () {
              if (!isUnlocked) {
                _showLockedHeroPrompt(currentHero);
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TopicSelectionScreen(
                    hero: _heroes[_currentHeroIndex],
                  ),
                ),
              );
            },
            onLeftPressed: _previousHero,
            onRightPressed: _nextHero,
          ),
        ],
      ),
    );
  }
}
