import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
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
  final Key? joystickTourKey;
  final Key? optionsPanelTourKey;

  const GameplayControls({
    super.key,
    required this.activeMonster,
    required this.selectedOptionIndex,
    required this.lastAnswerCorrect,
    required this.onDirectionChanged,
    required this.onOptionSelected,
    this.onSpeakWord,
    this.isSpeaking = false,
    this.joystickTourKey,
    this.optionsPanelTourKey,
  });

  @override
  Widget build(BuildContext context) {
    final monster = activeMonster;
    if (monster == null) {
      return Positioned(
        left: ResponsiveUtils.width(context, 48),
        bottom: ResponsiveUtils.height(context, 24),
        child: KeyedSubtree(
          key: joystickTourKey,
          child: _VirtualJoystick(
            key: const ValueKey('gameplay_joystick'),
            onDirectionChanged: onDirectionChanged,
          ),
        ),
      );
    }

    return Positioned(
      right: ResponsiveUtils.width(context, 14),
      bottom: ResponsiveUtils.height(context, 10),
      child: KeyedSubtree(
        key: optionsPanelTourKey,
        child: _WordOptionsBar(
          key: const ValueKey('word_options_panel'),
          monster: monster,
          selectedOptionIndex: selectedOptionIndex,
          lastAnswerCorrect: lastAnswerCorrect,
          onOptionSelected: onOptionSelected,
          onSpeakWord: monster.showSpeakerButton ? onSpeakWord : null,
          isSpeaking: isSpeaking,
        ),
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
    double size,
  ) {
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
    final outerSize = ResponsiveUtils.scale(context, 130);
    final knobSize = outerSize * 0.34;

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) => _updateFromLocalPosition(
        event.localPosition,
        outerSize,
      ),
      onPointerMove: (event) => _updateFromLocalPosition(
        event.localPosition,
        outerSize,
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
                color: AppColors.backgroundDark.withValues(alpha: 0.48),
                border: Border.all(
                  color: AppColors.buttonGoldDark.withValues(alpha: 0.65),
                  width: 1.4,
                ),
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
                        : AppColors.buttonGoldMid,
                    width: ResponsiveUtils.scale(context, 2.2),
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
    final hasWord = monster.promptWord.isNotEmpty;

    return AppPaintedPanel(
      width: ResponsiveUtils.width(context, 214),
      cornerLength: ResponsiveUtils.scale(context, 12),
      borderWidth: 2.2,
      backgroundColors: [
        AppColors.backgroundMid.withValues(alpha: 0.94),
        AppColors.backgroundDark.withValues(alpha: 0.96),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: ResponsiveUtils.paddingSymmetric(
                  context,
                  horizontal: 6,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.highlightCyan.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: AppColors.highlightCyan.withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                ),
                child: AppText(
                  text: monster.challengeMode.chipLabel,
                  fontSize: ResponsiveUtils.fontSize(context, 8),
                  fontWeight: FontWeight.bold,
                  color: AppColors.highlightCyan,
                ),
              ),
              if (monster.isBoss) ...[
                SizedBox(width: ResponsiveUtils.width(context, 5)),
                Container(
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.highlightMagenta.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: AppColors.highlightMagenta.withValues(alpha: 0.5),
                      width: 0.8,
                    ),
                  ),
                  child: AppText(
                    text: 'BOSS',
                    fontSize: ResponsiveUtils.fontSize(context, 8),
                    fontWeight: FontWeight.bold,
                    color: AppColors.highlightMagenta,
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 4)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppText(
                  text: monster.promptPrefix,
                  fontSize: ResponsiveUtils.fontSize(context, 10.5),
                  color: AppColors.textPrimary,
                ),
                if (hasWord)
                  AppText(
                    text: monster.promptWord,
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
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: (isSpeaking
                                ? AppColors.highlightCyan
                                : AppColors.accentGold)
                            .withValues(alpha: 0.18),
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
          if (monster.hasMissedCurrentWord) ...[
            SizedBox(height: ResponsiveUtils.height(context, 4)),
            Container(
              padding: ResponsiveUtils.paddingSymmetric(
                context,
                horizontal: 7,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.accentAmber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.buttonGoldMid.withValues(alpha: 0.7),
                  width: 0.9,
                ),
              ),
              child: AppText(
                text: 'Hint: ${monster.hintText}',
                fontSize: ResponsiveUtils.fontSize(context, 8.5),
                color: AppColors.buttonGoldLight,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
          SizedBox(height: ResponsiveUtils.height(context, 5)),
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
    List<Color>? borderColors;
    if (isPicked && lastAnswerCorrect != null) {
      bgColors = lastAnswerCorrect!
          ? const [AppColors.success, AppColors.backgroundDark]
          : const [AppColors.error, AppColors.backgroundDark];
      borderColors = lastAnswerCorrect!
          ? const [AppColors.success, AppColors.buttonGoldLight]
          : const [AppColors.error, AppColors.buttonGoldLight];
    }

    return AppPaintedButton(
      height: ResponsiveUtils.height(context, 31),
      cornerLength: ResponsiveUtils.scale(context, 8),
      borderWidth: 1.8,
      backgroundColors: bgColors,
      borderColors: borderColors,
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
