import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/hero_direction.dart';
import 'package:flutter/material.dart';

class GameplayControls extends StatelessWidget {
  final BattleMonster? activeMonster;
  final int? selectedOptionIndex;
  final bool? lastAnswerCorrect;
  final ValueChanged<HeroDirection?> onDirectionChanged;
  final ValueChanged<int> onOptionSelected;
  final VoidCallback? onSpeakWord;
  final bool isSpeaking;

  const GameplayControls({
    super.key,
    required this.activeMonster,
    required this.selectedOptionIndex,
    required this.lastAnswerCorrect,
    required this.onDirectionChanged,
    required this.onOptionSelected,
    this.onSpeakWord,
    this.isSpeaking = false,
  });

  @override
  Widget build(BuildContext context) {
    final monster = activeMonster;
    if (monster == null) {
      return Positioned(
        left: ResponsiveUtils.width(context, 60),
        bottom: ResponsiveUtils.height(context, 30),
        child: _VirtualJoystick(
          key: const ValueKey('gameplay_joystick'),
          onDirectionChanged: onDirectionChanged,
        ),
      );
    }

    return Positioned(
      right: ResponsiveUtils.width(context, 14),
      bottom: ResponsiveUtils.height(context, 10),
      child: _WordOptionsBar(
        key: const ValueKey('word_options_panel'),
        monster: monster,
        selectedOptionIndex: selectedOptionIndex,
        lastAnswerCorrect: lastAnswerCorrect,
        onOptionSelected: onOptionSelected,
        onSpeakWord: onSpeakWord,
        isSpeaking: isSpeaking,
      ),
    );
  }
}

class _VirtualJoystick extends StatefulWidget {
  final ValueChanged<HeroDirection?> onDirectionChanged;

  const _VirtualJoystick({
    super.key,
    required this.onDirectionChanged,
  });

  @override
  State<_VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<_VirtualJoystick> {
  Offset _knobOffset = Offset.zero;
  HeroDirection? _activeDirection;

  void _updateFromLocalPosition(
    Offset localPosition,
    double size, {
    required bool playSfxIfStarting,
  }) {
    if (!mounted) return;
    final center = Offset(size / 2, size / 2);
    final rawDelta = localPosition - center;
    final maxRadius = size * 0.28;
    final deadzone = size * 0.10;
    final distance = rawDelta.distance;

    final clampedOffset = distance > maxRadius && distance > 0
        ? rawDelta * (maxRadius / distance)
        : rawDelta;

    HeroDirection? nextDirection;
    if (distance >= deadzone) {
      if (rawDelta.dx.abs() >= rawDelta.dy.abs()) {
        nextDirection =
            rawDelta.dx >= 0 ? HeroDirection.right : HeroDirection.left;
      } else {
        nextDirection =
            rawDelta.dy >= 0 ? HeroDirection.down : HeroDirection.up;
      }
    }

    if (playSfxIfStarting &&
        _activeDirection == null &&
        nextDirection != null) {
      AudioService.instance.playSelect();
    }

    final directionChanged = _activeDirection != nextDirection;
    setState(() {
      _knobOffset = clampedOffset;
      _activeDirection = nextDirection;
    });
    if (directionChanged) {
      widget.onDirectionChanged(nextDirection);
    }
  }

  void _reset() {
    if (!mounted) return;
    final hadDirection = _activeDirection != null;
    if (_knobOffset != Offset.zero || hadDirection) {
      setState(() {
        _knobOffset = Offset.zero;
        _activeDirection = null;
      });
    }
    if (hadDirection) {
      widget.onDirectionChanged(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final outerSize = ResponsiveUtils.scale(context, 134);
    final knobSize = outerSize * 0.34;

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) => _updateFromLocalPosition(
        event.localPosition,
        outerSize,
        playSfxIfStarting: true,
      ),
      onPointerMove: (event) => _updateFromLocalPosition(
        event.localPosition,
        outerSize,
        playSfxIfStarting: false,
      ),
      onPointerUp: (_) => _reset(),
      onPointerCancel: (_) => _reset(),
      child: SizedBox(
        width: outerSize,
        height: outerSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: outerSize * 0.72,
              height: outerSize * 0.72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.backgroundDark.withValues(alpha: 0.45),
              ),
            ),
            Image.asset(
              AssetPaths.joystick,
              width: outerSize,
              height: outerSize,
              fit: BoxFit.contain,
            ),
            Transform.translate(
              offset: _knobOffset,
              child: Container(
                width: knobSize,
                height: knobSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [
                      AppColors.highlightCyan,
                      AppColors.buttonBlueLight,
                      AppColors.buttonBlueDark,
                    ],
                  ),
                  border: Border.all(
                    color: _activeDirection != null
                        ? AppColors.accentGold
                        : AppColors.buttonGoldDark,
                    width: ResponsiveUtils.scale(context, 2.5),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WordOptionsBar extends StatelessWidget {
  final BattleMonster monster;
  final int? selectedOptionIndex;
  final bool? lastAnswerCorrect;
  final ValueChanged<int> onOptionSelected;
  final VoidCallback? onSpeakWord;
  final bool isSpeaking;

  const _WordOptionsBar({
    super.key,
    required this.monster,
    required this.selectedOptionIndex,
    required this.lastAnswerCorrect,
    required this.onOptionSelected,
    this.onSpeakWord,
    this.isSpeaking = false,
  });

  @override
  Widget build(BuildContext context) {
    final options = monster.options;
    final buttonGap = ResponsiveUtils.height(context, 5);

    return AppPaintedPanel(
      width: ResponsiveUtils.width(context, 192),
      cornerLength: ResponsiveUtils.scale(context, 12),
      borderWidth: ResponsiveUtils.scale(context, 2.2),
      backgroundColors: [
        AppColors.backgroundDark.withValues(alpha: 0.92),
        AppColors.buttonBlueDark.withValues(alpha: 0.95),
      ],
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 10,
        vertical: 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppText(
                  text: 'Translate: ',
                  fontSize: ResponsiveUtils.fontSize(context, 11),
                  color: AppColors.textPrimary,
                ),
                AppText(
                  text: monster.currentWord.spanish,
                  fontSize: ResponsiveUtils.fontSize(context, 12.5),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                ),
                if (onSpeakWord != null) ...[
                  SizedBox(width: ResponsiveUtils.width(context, 5)),
                  InkWell(
                    key: const ValueKey('gameplay_word_speaker'),
                    onTap: onSpeakWord,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: (isSpeaking
                                ? AppColors.highlightCyan
                                : AppColors.accentGold)
                            .withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSpeaking
                              ? AppColors.highlightCyan
                              : AppColors.accentGold,
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.volume_up_rounded,
                        size: ResponsiveUtils.scale(context, 14),
                        color: isSpeaking
                            ? AppColors.highlightCyan
                            : AppColors.accentGold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          for (int i = 0; i < options.length; i++) ...[
            if (i > 0) SizedBox(height: buttonGap),
            _optionButton(context, i, options[i]),
          ],
        ],
      ),
    );
  }

  Widget _optionButton(BuildContext context, int index, String text) {
    final isPicked = selectedOptionIndex == index;
    List<Color>? bgColors;
    if (isPicked && lastAnswerCorrect != null) {
      bgColors = lastAnswerCorrect!
          ? const [AppColors.success, AppColors.backgroundDark]
          : const [AppColors.error, AppColors.backgroundDark];
    }

    return AppPaintedButton(
      height: ResponsiveUtils.height(context, 32),
      cornerLength: ResponsiveUtils.scale(context, 8),
      borderWidth: ResponsiveUtils.scale(context, 1.8),
      backgroundColors: bgColors,
      padding: ResponsiveUtils.paddingSymmetric(context, horizontal: 8),
      onPressed:
          selectedOptionIndex == null ? () => onOptionSelected(index) : null,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AppText(
          text: text,
          fontSize: ResponsiveUtils.fontSize(context, 12),
          fontWeight: FontWeight.bold,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
