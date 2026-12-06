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

  const GameplayControls({
    super.key,
    required this.activeMonster,
    required this.selectedOptionIndex,
    required this.lastAnswerCorrect,
    required this.onDirectionChanged,
    required this.onOptionSelected,
  });

  @override
  Widget build(BuildContext context) {
    final monster = activeMonster;
    if (monster == null) {
      return Positioned(
        left: ResponsiveUtils.width(context, 20),
        bottom: ResponsiveUtils.height(context, 14),
        child: _DirectionalPad(onDirectionChanged: onDirectionChanged),
      );
    }

    return Positioned(
      left: ResponsiveUtils.width(context, 70),
      right: ResponsiveUtils.width(context, 70),
      bottom: ResponsiveUtils.height(context, 10),
      child: _WordOptionsBar(
        monster: monster,
        selectedOptionIndex: selectedOptionIndex,
        lastAnswerCorrect: lastAnswerCorrect,
        onOptionSelected: onOptionSelected,
      ),
    );
  }
}

class _DirectionalPad extends StatelessWidget {
  final ValueChanged<HeroDirection?> onDirectionChanged;

  const _DirectionalPad({required this.onDirectionChanged});

  @override
  Widget build(BuildContext context) {
    final btnSize = ResponsiveUtils.scale(context, 42);
    final gap = ResponsiveUtils.scale(context, 4);

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 14),
      borderWidth: ResponsiveUtils.scale(context, 2),
      backgroundColors: [
        AppColors.backgroundDark.withValues(alpha: 0.72),
        AppColors.buttonBlueDark.withValues(alpha: 0.85),
      ],
      padding: EdgeInsets.all(ResponsiveUtils.scale(context, 8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DirectionButton(
            key: const ValueKey('dir_up'),
            icon: Icons.keyboard_arrow_up_rounded,
            size: btnSize,
            direction: HeroDirection.up,
            onDirectionChanged: onDirectionChanged,
          ),
          SizedBox(height: gap),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DirectionButton(
                key: const ValueKey('dir_left'),
                icon: Icons.keyboard_arrow_left_rounded,
                size: btnSize,
                direction: HeroDirection.left,
                onDirectionChanged: onDirectionChanged,
              ),
              SizedBox(width: gap),
              SizedBox(
                width: btnSize,
                height: btnSize,
                child: Padding(
                  padding: EdgeInsets.all(ResponsiveUtils.scale(context, 6)),
                  child: Image.asset(
                    AssetPaths.joystick,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              SizedBox(width: gap),
              _DirectionButton(
                key: const ValueKey('dir_right'),
                icon: Icons.keyboard_arrow_right_rounded,
                size: btnSize,
                direction: HeroDirection.right,
                onDirectionChanged: onDirectionChanged,
              ),
            ],
          ),
          SizedBox(height: gap),
          _DirectionButton(
            key: const ValueKey('dir_down'),
            icon: Icons.keyboard_arrow_down_rounded,
            size: btnSize,
            direction: HeroDirection.down,
            onDirectionChanged: onDirectionChanged,
          ),
        ],
      ),
    );
  }
}

class _DirectionButton extends StatefulWidget {
  final IconData icon;
  final double size;
  final HeroDirection direction;
  final ValueChanged<HeroDirection?> onDirectionChanged;

  const _DirectionButton({
    super.key,
    required this.icon,
    required this.size,
    required this.direction,
    required this.onDirectionChanged,
  });

  @override
  State<_DirectionButton> createState() => _DirectionButtonState();
}

class _DirectionButtonState extends State<_DirectionButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    if (value) {
      AudioService.instance.playSelect();
    }
    setState(() => _pressed = value);
    widget.onDirectionChanged(value ? widget.direction : null);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 60),
        child: AppPaintedPanel(
          width: widget.size,
          height: widget.size,
          cornerLength: ResponsiveUtils.scale(context, 8),
          borderWidth: ResponsiveUtils.scale(context, 2),
          backgroundColors: _pressed
              ? AppColors.paintedGoldBackgroundColor
              : AppColors.paintedBackgroundColor,
          padding: EdgeInsets.zero,
          child: Center(
            child: Icon(
              widget.icon,
              size: widget.size * 0.65,
              color: _pressed ? AppColors.textOnParchment : AppColors.textPrimary,
            ),
          ),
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

  const _WordOptionsBar({
    required this.monster,
    required this.selectedOptionIndex,
    required this.lastAnswerCorrect,
    required this.onOptionSelected,
  });

  @override
  Widget build(BuildContext context) {
    final options = monster.options;

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 14),
      borderWidth: ResponsiveUtils.scale(context, 2.5),
      backgroundColors: [
        AppColors.backgroundDark.withValues(alpha: 0.92),
        AppColors.buttonBlueDark.withValues(alpha: 0.95),
      ],
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 14,
        vertical: 10,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppText(
                text: 'Translate: ',
                fontSize: ResponsiveUtils.fontSize(context, 12.5),
                color: AppColors.textPrimary,
              ),
              AppText(
                text: monster.currentWord.spanish,
                fontSize: ResponsiveUtils.fontSize(context, 14.5),
                fontWeight: FontWeight.bold,
                color: AppColors.accentGold,
              ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 8)),
          Row(
            children: [
              Expanded(child: _optionButton(context, 0, options[0])),
              SizedBox(width: ResponsiveUtils.width(context, 10)),
              Expanded(child: _optionButton(context, 1, options[1])),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 8)),
          Row(
            children: [
              Expanded(child: _optionButton(context, 2, options[2])),
              SizedBox(width: ResponsiveUtils.width(context, 10)),
              Expanded(child: _optionButton(context, 3, options[3])),
            ],
          ),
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
      height: ResponsiveUtils.height(context, 38),
      cornerLength: ResponsiveUtils.scale(context, 9),
      borderWidth: ResponsiveUtils.scale(context, 2),
      backgroundColors: bgColors,
      padding: ResponsiveUtils.paddingSymmetric(context, horizontal: 8),
      onPressed:
          selectedOptionIndex == null ? () => onOptionSelected(index) : null,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AppText(
          text: text,
          fontSize: ResponsiveUtils.fontSize(context, 13),
          fontWeight: FontWeight.bold,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
