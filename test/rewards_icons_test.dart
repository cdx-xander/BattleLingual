import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/features/achievements/screens/achievements_screen.dart';
import 'package:battlelingual/features/gameplay/widgets/gameplay_end_overlay.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/widgets/lobby_player_profile.dart';
import 'package:battlelingual/features/shop/screen/shop_screen.dart';
import 'package:battlelingual/features/upgrade/screens/upgrade_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Finder imageByAsset(String assetPath) {
    return find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == assetPath,
    );
  }

  void setLandscapeViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(874, 402);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets(
      'GameplayEndOverlay displays Coin, Gem, and EXP asset icons for both Victory and Defeat',
      (WidgetTester tester) async {
    setLandscapeViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              GameplayEndOverlay(
                isVictory: true,
                mapName: 'Frost Peaks',
                topicName: 'Greetings',
                monstersDefeated: 5,
                totalMonsters: 5,
                correctAnswers: 10,
                wrongAnswers: 0,
                coinsEarned: 590,
                gemsEarned: 40,
                expEarned: 300,
                onRetryPressed: () {},
                onLobbyPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('VICTORY REWARDS'), findsOneWidget);
    expect(find.text('+590'), findsOneWidget);
    expect(find.text('+40'), findsOneWidget);
    expect(find.text('+300 EXP'), findsOneWidget);
    expect(imageByAsset(AssetPaths.coinIcon), findsOneWidget);
    expect(imageByAsset(AssetPaths.gemIcon), findsOneWidget);
    expect(imageByAsset(AssetPaths.expIcon), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              GameplayEndOverlay(
                isVictory: false,
                mapName: 'Frost Peaks',
                topicName: 'Greetings',
                monstersDefeated: 2,
                totalMonsters: 5,
                correctAnswers: 3,
                wrongAnswers: 3,
                coinsEarned: 120,
                gemsEarned: 6,
                expEarned: 75,
                onRetryPressed: () {},
                onLobbyPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('DEFEAT REWARDS EARNED'), findsOneWidget);
    expect(find.text('+120'), findsOneWidget);
    expect(find.text('+6'), findsOneWidget);
    expect(find.text('+75 EXP'), findsOneWidget);
    expect(imageByAsset(AssetPaths.coinIcon), findsOneWidget);
    expect(imageByAsset(AssetPaths.gemIcon), findsOneWidget);
    expect(imageByAsset(AssetPaths.expIcon), findsOneWidget);
  });

  testWidgets(
      'Shop, Achievements, Upgrade, and Lobby profile use coin, gem, and exp image icons',
      (WidgetTester tester) async {
    setLandscapeViewport(tester);

    // Shop uses Gem asset icon for hero purchase price
    await tester.pumpWidget(const MaterialApp(home: ShopScreen()));
    await tester.pump();
    expect(imageByAsset(AssetPaths.gemIcon), findsOneWidget);
    expect(find.byIcon(Icons.diamond_rounded), findsNothing);

    // Achievements uses Coin and Gem asset icons on reward cards
    await tester.pumpWidget(const MaterialApp(home: AchievementsScreen()));
    await tester.pump();
    expect(imageByAsset(AssetPaths.coinIcon), findsAtLeastNWidgets(1));
    expect(imageByAsset(AssetPaths.gemIcon), findsAtLeastNWidgets(1));
    expect(find.byIcon(Icons.diamond_rounded), findsNothing);
    expect(find.byIcon(Icons.monetization_on_rounded), findsNothing);

    // Upgrade uses Coin asset icon for upgrade cost
    await tester.pumpWidget(
      MaterialApp(
        home: UpgradeScreen(initialHero: defaultLobbyHeroes.first),
      ),
    );
    await tester.pump();
    expect(imageByAsset(AssetPaths.coinIcon), findsOneWidget);
    expect(find.byIcon(Icons.monetization_on_rounded), findsNothing);

    // Lobby profile uses EXP asset icon beside EXP counter
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 240,
            height: 70,
            child: LobbyPlayerProfile(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(imageByAsset(AssetPaths.expIcon), findsOneWidget);
    expect(find.text('EXP 100/300'), findsOneWidget);
  });
}
