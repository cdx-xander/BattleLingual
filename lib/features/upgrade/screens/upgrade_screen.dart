import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/upgrade/models/upgrade_result.dart';
import 'package:battlelingual/features/upgrade/widgets/upgrade_background.dart';
import 'package:battlelingual/features/upgrade/widgets/upgrade_details_panel.dart';
import 'package:battlelingual/features/upgrade/widgets/upgrade_header.dart';
import 'package:battlelingual/features/upgrade/widgets/upgrade_hero_panel.dart';
import 'package:flutter/material.dart';

class UpgradeScreen extends StatefulWidget {
  final LobbyHero initialHero;
  final int initialCoins;
  final int gems;

  UpgradeScreen({
    super.key,
    LobbyHero? initialHero,
    this.initialCoins = 0,
    this.gems = 0,
  }) : initialHero = initialHero ?? defaultLobbyHeroes.first;

  @override
  State<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends State<UpgradeScreen>
    with SingleTickerProviderStateMixin {
  final GameStateService _state = GameStateService.instance;
  late LobbyHero _hero;
  late int _coins;
  late int _gems;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _syncFromState();
    _state.addListener(_syncFromState);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.08)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.08, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 55,
      ),
    ]).animate(_pulseController);
  }

  void _syncFromState() {
    if (_state.isSignedIn) {
      final matched = _state.lobbyHeroes.firstWhere(
        (h) => h.id == widget.initialHero.id,
        orElse: () => _state.equippedHero,
      );
      if (mounted) {
        setState(() {
          _hero = matched;
          _coins = _state.coins;
          _gems = _state.gems;
        });
      } else {
        _hero = matched;
        _coins = _state.coins;
        _gems = _state.gems;
      }
    } else {
      _hero = widget.initialHero;
      _coins = widget.initialCoins;
      _gems = widget.gems;
    }
  }

  @override
  void dispose() {
    _state.removeListener(_syncFromState);
    _pulseController.dispose();
    super.dispose();
  }

  void _popWithResult() {
    Navigator.of(context).pop(
      UpgradeResult(hero: _hero, coins: _coins),
    );
  }

  Future<void> _upgradeHero() async {
    if (_state.isSignedIn) {
      final res = await _state.upgradeHero(_hero.id);
      if (!mounted) return;
      if (res.success) {
        _pulseController.forward(from: 0);
      }
      _showFeedback(
        res.message,
        res.success ? AppColors.success : AppColors.error,
      );
      return;
    }

    if (_hero.isMaxLevel) {
      _showFeedback(
        '${_hero.name} is already at max level!',
        AppColors.accentAmber,
      );
      return;
    }

    final cost = _hero.upgradeCost;
    if (_coins < cost) {
      _showFeedback(
        'Not enough coins to upgrade ${_hero.name}.',
        AppColors.error,
      );
      return;
    }

    final upgradedHero = _hero.upgraded();
    setState(() {
      _coins -= cost;
      _hero = upgradedHero;
    });
    _pulseController.forward(from: 0);
    _showFeedback(
      '${upgradedHero.name} upgraded to Lv. ${upgradedHero.level}!',
      AppColors.success,
    );
  }

  void _showFeedback(String message, Color backgroundColor) {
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _popWithResult();
        }
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const UpgradeBackground(),

            // TOP HEADER
            Positioned(
              top: ResponsiveUtils.height(context, 10),
              left: ResponsiveUtils.width(context, 18),
              right: ResponsiveUtils.width(context, 18),
              height: ResponsiveUtils.height(context, 48),
              child: UpgradeHeader(
                coinAmount: _formatAmount(_coins),
                gemAmount: _formatAmount(_gems),
                onBackPressed: _popWithResult,
              ),
            ),

            // MAIN CONTENT (LEFT HERO GIF + RIGHT UPGRADE STATS & ACTION)
            Positioned(
              top: ResponsiveUtils.height(context, 66),
              bottom: ResponsiveUtils.height(context, 12),
              left: ResponsiveUtils.width(context, 18),
              right: ResponsiveUtils.width(context, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: ResponsiveUtils.width(context, 285),
                    child: UpgradeHeroPanel(
                      hero: _hero,
                      scaleAnimation: _pulseScale,
                    ),
                  ),
                  SizedBox(width: ResponsiveUtils.width(context, 14)),
                  Expanded(
                    child: UpgradeDetailsPanel(
                      hero: _hero,
                      coins: _coins,
                      onUpgradePressed: _upgradeHero,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
