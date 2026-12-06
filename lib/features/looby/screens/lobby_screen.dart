import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/screens/topic_selection_screen.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/widgets/lobby_background.dart';
import 'package:battlelingual/features/settings/widgets/settings_modal.dart';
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
  late List<LobbyHero> _heroes;
  int _currentHeroIndex = 0;
  int _coins = 12500;
  final int _gems = 1500;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _heroes = List<LobbyHero>.from(defaultLobbyHeroes);
    AudioService.instance.startLobbyMusic();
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
  }

  void _nextHero() {
    setState(() {
      _currentHeroIndex = (_currentHeroIndex + 1) % _heroes.length;
    });
  }

  Future<void> _openUpgradeScreen() async {
    final currentHero = _heroes[_currentHeroIndex];
    final result = await Navigator.push<UpgradeResult>(
      context,
      MaterialPageRoute(
        builder: (_) => UpgradeScreen(
          initialHero: currentHero,
          initialCoins: _coins,
          gems: _gems,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _heroes[_currentHeroIndex] = result.hero;
      _coins = result.coins;
    });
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

    return Scaffold(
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
              child: Image.asset(
                currentHero.gifPath,
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
                gaplessPlayback: true,
              ),
            ),
          ),

          // PLAYER PROFILE
          Positioned(
            top: ResponsiveUtils.height(context, 20),
            left: ResponsiveUtils.width(context, 20),
            width: ResponsiveUtils.width(context, 220),
            height: ResponsiveUtils.height(context, 70),
            child: const LobbyPlayerProfile(
              username: 'Alexander',
              currentExp: 200,
              maxExp: 500,
              profileImage: AssetPaths.profileImage,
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
              coinAmount: _formatAmount(_coins),
              gemAmount: _formatAmount(_gems),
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
