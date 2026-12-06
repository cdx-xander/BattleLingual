import 'package:battlelingual/core/components/app_back_button.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/screens/gameplay_screen.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:flutter/material.dart';

class TopicSelectionScreen extends StatelessWidget {
  final LobbyHero hero;

  TopicSelectionScreen({
    super.key,
    LobbyHero? hero,
  }) : hero = hero ?? defaultLobbyHeroes.first;

  void _startBattle(BuildContext context, LibraryCategory topic) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameplayScreen(
          hero: hero,
          topic: topic,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const categories = LibraryCategory.values;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AssetPaths.lobbyBackground,
            fit: BoxFit.cover,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.backgroundDark.withValues(alpha: 0.55),
                  AppColors.backgroundMid.withValues(alpha: 0.45),
                  AppColors.backgroundDark.withValues(alpha: 0.70),
                ],
              ),
            ),
          ),

          // TOP HEADER
          Positioned(
            top: ResponsiveUtils.height(context, 10),
            left: ResponsiveUtils.width(context, 18),
            right: ResponsiveUtils.width(context, 18),
            height: ResponsiveUtils.height(context, 48),
            child: Row(
              children: [
                const AppBackButton(),
                SizedBox(width: ResponsiveUtils.width(context, 14)),
                AppPaintedPanel(
                  width: ResponsiveUtils.width(context, 235),
                  height: ResponsiveUtils.height(context, 42),
                  cornerLength: ResponsiveUtils.scale(context, 12),
                  borderWidth: ResponsiveUtils.scale(context, 2.5),
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        AssetPaths.gameLogo,
                        height: ResponsiveUtils.height(context, 24),
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 8)),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AppText(
                            text: 'SELECT TOPIC',
                            fontSize: ResponsiveUtils.fontSize(context, 17),
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                AppPaintedPanel(
                  height: ResponsiveUtils.height(context, 38),
                  cornerLength: ResponsiveUtils.scale(context, 10),
                  borderWidth: ResponsiveUtils.scale(context, 2),
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shield_rounded,
                        color: AppColors.accentGold,
                        size: ResponsiveUtils.scale(context, 16),
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 6)),
                      AppText(
                        text: '${hero.name}  •  Lv. ${hero.level}',
                        fontSize: ResponsiveUtils.fontSize(context, 12),
                        fontWeight: FontWeight.bold,
                        color: AppColors.accentGold,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // TOPIC GRID
          Positioned(
            top: ResponsiveUtils.height(context, 70),
            bottom: ResponsiveUtils.height(context, 14),
            left: ResponsiveUtils.width(context, 24),
            right: ResponsiveUtils.width(context, 24),
            child: AppPaintedPanel(
              cornerLength: ResponsiveUtils.scale(context, 16),
              borderWidth: ResponsiveUtils.scale(context, 3),
              padding: ResponsiveUtils.paddingAll(context, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: AppText(
                      text:
                          'Choose a Spanish vocabulary topic to battle monsters on a random map!',
                      fontSize: ResponsiveUtils.fontSize(context, 12),
                      color: AppColors.textPrimary.withValues(alpha: 0.9),
                    ),
                  ),
                  SizedBox(height: ResponsiveUtils.height(context, 10)),
                  Expanded(
                    child: GridView.builder(
                      itemCount: categories.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: ResponsiveUtils.height(context, 10),
                        crossAxisSpacing: ResponsiveUtils.width(context, 10),
                        childAspectRatio: 1.55,
                      ),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final wordCount = defaultSpanishLibraryWords
                            .where((w) => w.category == category)
                            .length;

                        return AppPaintedButton(
                          cornerLength: ResponsiveUtils.scale(context, 12),
                          borderWidth: ResponsiveUtils.scale(context, 2.2),
                          borderColors: [
                            category.accentColor,
                            AppColors.buttonGoldLight,
                            category.accentColor,
                          ],
                          padding: ResponsiveUtils.paddingAll(context, 8),
                          onPressed: () => _startBattle(context, category),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                category.icon,
                                color: category.accentColor,
                                size: ResponsiveUtils.scale(context, 26),
                              ),
                              SizedBox(
                                height: ResponsiveUtils.height(context, 4),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: AppText(
                                  text: category.label,
                                  fontSize:
                                      ResponsiveUtils.fontSize(context, 13.5),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: AppText(
                                  text:
                                      '${category.spanishTitle} • $wordCount words',
                                  fontSize:
                                      ResponsiveUtils.fontSize(context, 9.5),
                                  color: AppColors.accentGold,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
