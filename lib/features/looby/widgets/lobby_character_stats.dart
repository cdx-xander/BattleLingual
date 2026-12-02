import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class LobbyCharacterStats extends StatelessWidget {
  final String characterName;

  final double currentHealth;
  final double maxHealth;

  final double currentDefense;
  final double maxDefense;

  final double currentAttack;
  final double maxAttack;

  const LobbyCharacterStats({
    super.key,
    required this.characterName,
    required this.currentHealth,
    required this.maxHealth,
    required this.currentDefense,
    required this.maxDefense,
    required this.currentAttack,
    required this.maxAttack,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: ResponsiveUtils.height(context, 30),
          bottom: 0,
          left: 0,
          right: 0,
          child: AppPaintedPanel(
            cornerLength: ResponsiveUtils.height(context, 15),
            borderWidth: ResponsiveUtils.height(context, 3),
            child: Padding(
              padding: ResponsiveUtils.paddingOnly(context,top: 1,bottom: 1, left: 1, right: 5),
              child: Column(
                children: [
                  Expanded(
                    child: _statRow(
                      text: 'Health',
                      currentValue: currentHealth,
                      maxValue: maxHealth,
                      color: Colors.red,
                      iconPath: AssetPaths.hpIcon,
                      context: context,
                    ),
                  ),

                  SizedBox(height: ResponsiveUtils.height(context, 5)),

                  Expanded(
                    child: _statRow(
                      text: 'Defense',
                      currentValue: currentDefense,
                      maxValue: maxDefense,
                      color: const Color(0xFF93D792),
                      iconPath: AssetPaths.shieldIcon,
                      context: context,
                    ),
                  ),

                  SizedBox(height: ResponsiveUtils.height(context, 5)),

                  Expanded(
                    child: _statRow(
                      text: 'Attack',
                      currentValue: currentAttack,
                      maxValue: maxAttack,
                      color: const Color(0xFF7F36F4),
                      iconPath: AssetPaths.swordIcon,
                      context: context,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        Positioned(
          top: 0,
          height: ResponsiveUtils.height(context, 40),
          left: ResponsiveUtils.width(context, 20),
          right: ResponsiveUtils.width(context, 20),
          child: AppPaintedPanel(
            cornerLength: ResponsiveUtils.height(context, 15),
            borderWidth: ResponsiveUtils.height(context, 3),
            child: Center(
              child: AppText(text: characterName,
              fontSize: ResponsiveUtils.fontSize(context, 20),),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statRow({
    required String text,
    required double currentValue,
    required double maxValue,
    required Color color,
    required String iconPath,
    required BuildContext context,
  }) {
    return Row(
      children: [
        SvgPicture.asset(
          iconPath,
          width: ResponsiveUtils.width(context, 40),
        ),
    
        SizedBox(width: ResponsiveUtils.width(context, 5)),    

        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: ResponsiveUtils.height(context, 20),
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppText(text: text),
                ),
              ),
    
              SizedBox(height: ResponsiveUtils.height(context, 1)),

              LinearProgressIndicator(
                backgroundColor: AppColors.statsBg,
                value: currentValue / maxValue,
                minHeight: ResponsiveUtils.height(context, 5),
                color: color,
              )
             
            ],
          ),
        ),
      ],
    );
  }
}
