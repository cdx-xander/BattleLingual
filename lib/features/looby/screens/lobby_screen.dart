
import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/widgets/lobby_background.dart';
import 'package:flutter/material.dart';


import '../widgets/lobby_player_profile.dart';
import '../widgets/lobby_character_stats.dart';
import '../widgets/lobby_currency_section.dart';
import '../widgets/lobby_buttons.dart';

class LobbyScreen extends StatelessWidget {
  const LobbyScreen({super.key});

  @override
  Widget build(BuildContext context) {

          return Stack(
            children: [
              // BACKGROUND
              const LobbyBackground(),

              // PLAYER PROFILE
              Positioned(
                top: ResponsiveUtils.height(context, 20),
                left: ResponsiveUtils.width(context, 20),
                width: ResponsiveUtils.width(context, 220),
                height: ResponsiveUtils.height(context, 70),
                child: LobbyPlayerProfile(username: 'Alexander',currentExp: 200,maxExp: 500,profileImage: AssetPaths.profileImage,),
              ),

              // CHARACTER STATS
              Positioned(
                top: ResponsiveUtils.height(context, 110),
                left: ResponsiveUtils.width(context, 30),
                width: ResponsiveUtils.width(context, 170),
                height: ResponsiveUtils.height(context, 170),
                child: LobbyCharacterStats(
                  characterName: 'Levi',
                  currentAttack: 23,
                  currentDefense: 30,
                  currentHealth: 23,
                  maxAttack: 100,
                  maxDefense: 100,
                  maxHealth: 100,
                ),
              ),

              // CURRENCY
              Positioned(
                top: ResponsiveUtils.height(context, 20),
                right: ResponsiveUtils.width(context, 70),
                height: ResponsiveUtils.height(context, 45),
                child: LobbyCurrencySection(coinAmount: '1000000000', gemAmount: '100'),
              ),

              // BUTTONS
              LobbyButtons(
                onSettingsPressed: () {
                  // TODO: Navigate to settings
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
                onUpgradePressed: () {
                  // TODO: Navigate to upgrade
                },
                onPlayPressed: () {
                  // TODO: Navigate to battle
                },
                onLeftPressed: () {
                  // TODO: Navigate to left
                },
                onRightPressed: () {
                  // TODO: Navigate to right
                }

              ),
            ],
          );

  }
}
