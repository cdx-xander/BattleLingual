import 'package:battlelingual/core/components/app_center_toast.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/format_utils.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/upgrade/controller/upgrade_controller.dart';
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
  late final UpgradeController _controller;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _controller = UpgradeController(
      initialHero: widget.initialHero,
      initialCoins: widget.initialCoins,
      initialGems: widget.gems,
    );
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

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _popWithResult() {
    Navigator.of(context).pop(
      UpgradeResult(hero: _controller.hero, coins: _controller.coins),
    );
  }

  Future<void> _onUpgradePressed() async {
    final res = await _controller.performUpgrade();
    if (!mounted) return;
    if (res.success) {
      _pulseController.forward(from: 0);
      AudioService.instance.playUpgrade();
    }
    final tone = res.success
        ? AppNoticeTone.success
        : (_controller.hero.isMaxLevel
            ? AppNoticeTone.warning
            : AppNoticeTone.error);
    showCenterNoticeModal(
      context,
      message: res.message,
      tone: tone,
    );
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
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return Stack(
              fit: StackFit.expand,
              children: [
                const UpgradeBackground(),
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
                          child: UpgradeHeader(
                            coinAmount: formatCurrencyAmount(_controller.coins),
                            gemAmount: formatCurrencyAmount(_controller.gems),
                            onBackPressed: _popWithResult,
                          ),
                        ),
                        SizedBox(height: ResponsiveUtils.height(context, 8)),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 36,
                                child: UpgradeHeroPanel(
                                  hero: _controller.hero,
                                  scaleAnimation: _pulseScale,
                                ),
                              ),
                              SizedBox(
                                width: ResponsiveUtils.width(context, 12),
                              ),
                              Expanded(
                                flex: 64,
                                child: UpgradeDetailsPanel(
                                  hero: _controller.hero,
                                  coins: _controller.coins,
                                  onUpgradePressed: _onUpgradePressed,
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
      ),
    );
  }
}
