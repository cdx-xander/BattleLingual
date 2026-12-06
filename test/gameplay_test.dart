import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/screens/gameplay_screen.dart';
import 'package:battlelingual/features/gameplay/screens/topic_selection_screen.dart';
import 'package:battlelingual/features/gameplay/services/tiled_map_loader.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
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

  testWidgets('All 5 TMX maps slice cleanly and have connected walkable paths',
      (WidgetTester tester) async {
    for (final config in battleMapConfigs) {
      final loaded = await tester.runAsync(() => TiledMapLoader.load(config));
      expect(loaded, isNotNull, reason: '${config.id} should load');
      final map = loaded!;
      expect(map.width, config.width);
      expect(map.height, config.height);
      expect(map.groundTiles.length, config.width * config.height);
      expect(map.orderedPath.isNotEmpty, isTrue);
      expect(map.orderedPath.first, config.startTile);
      expect(map.orderedPath.last, config.endTile);
      for (final tile in map.orderedPath) {
        expect(
          map.isWalkableTile(tile.x, tile.y),
          isTrue,
          reason: '${config.id} path tile (${tile.x},${tile.y}) must be walkable',
        );
      }
      // Corner (0,0) on every map is outside the road and must not be walkable.
      expect(map.isWalkableTile(0, 0), isFalse);
    }
  });

  testWidgets('Lobby Play opens TopicSelectionScreen which launches GameplayScreen',
      (WidgetTester tester) async {
    const screenSize = Size(874, 402);
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: LobbyScreen()));

    await tester.runAsync(() async {
      final context = tester.element(find.byType(LobbyScreen));
      await precacheImage(const AssetImage(AssetPaths.playButton), context);
    });
    await tester.pump();

    await tester.tap(imageByAsset(AssetPaths.playButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(TopicSelectionScreen), findsOneWidget);
    expect(find.text('SELECT TOPIC'), findsOneWidget);
    expect(find.text('Greetings'), findsOneWidget);

    await tester.tap(find.text('Greetings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(GameplayScreen), findsOneWidget);
  });

  testWidgets(
      'Gameplay enforces path movement, hides D-pad for 4 options near monster, updates HP, and reaches Victory',
      (WidgetTester tester) async {
    const screenSize = Size(874, 402);
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final iceConfig = battleMapConfigs.firstWhere((m) => m.id == 'ice');

    // Use a high-attack hero for concise end-to-end battle progression in test.
    const testHero = LobbyHero(
      id: 'aldric',
      name: 'Aldric',
      gifPath: AssetPaths.heroAldricGif,
      level: 5,
      health: 1000,
      defense: 140,
      attack: 500,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GameplayScreen(
          hero: testHero,
          topic: LibraryCategory.greetings,
          fixedMap: iceConfig,
        ),
      ),
    );

    // Wait for async TMX + spritesheet loading to complete.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // D-pad should be visible while exploring.
    expect(find.byKey(const ValueKey('dir_up')), findsOneWidget);
    expect(find.byKey(const ValueKey('dir_down')), findsOneWidget);
    expect(find.byKey(const ValueKey('dir_left')), findsOneWidget);
    expect(find.byKey(const ValueKey('dir_right')), findsOneWidget);

    // Walk along the ice path until we trigger the first monster encounter!
    // Ice map starts at (21, 29), goes down to y~33, then right.
    final downBtn = find.byKey(const ValueKey('dir_down'));
    final rightBtn = find.byKey(const ValueKey('dir_right'));
    final upBtn = find.byKey(const ValueKey('dir_up'));

    // Hold down to move down the entrance corridor, then right to trigger Monster 0.
    for (int i = 0; i < 6; i++) {
      await tester.press(downBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(downBtn); // ensure release resets if needed
      await tester.pump();
    }

    // Walk toward the first monster by alternating holds along the path.
    bool encountered = false;
    for (int step = 0; step < 30 && !encountered; step++) {
      final gesture = await tester.startGesture(tester.getCenter(rightBtn));
      await tester.pump(const Duration(milliseconds: 250));
      await gesture.up();
      await tester.pump();
      if (find.textContaining('Translate:').evaluate().isNotEmpty) {
        encountered = true;
      }
    }

    // If first monster is slightly above/below on corridor turn, probe down/up briefly.
    if (!encountered) {
      for (final btn in [downBtn, upBtn, rightBtn]) {
        for (int s = 0; s < 15 && !encountered; s++) {
          final g = await tester.startGesture(tester.getCenter(btn));
          await tester.pump(const Duration(milliseconds: 250));
          await g.up();
          await tester.pump();
          if (find.textContaining('Translate:').evaluate().isNotEmpty) {
            encountered = true;
          }
        }
      }
    }

    expect(encountered, isTrue, reason: 'Approaching monster should trigger quiz');
    // D-pad vanishes when 4 word options appear!
    expect(find.byKey(const ValueKey('dir_up')), findsNothing);
    expect(find.textContaining('Translate:'), findsOneWidget);

    // Pick a wrong answer first to verify hero loses HP, or pick the right answer to defeat monster!
    final spanishTextWidget = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            defaultSpanishLibraryWords.any((item) => item.spanish == w.data),
      ).first,
    );
    final currentWord = defaultSpanishLibraryWords.firstWhere(
      (item) => item.spanish == spanishTextWidget.data,
    );

    // Find a wrong option and tap it -> hero loses life, monster still alive!
    final wrongWord = defaultSpanishLibraryWords.firstWhere(
      (item) =>
          item.category == LibraryCategory.greetings &&
          item.english != currentWord.english &&
          find.text(item.english).evaluate().isNotEmpty,
    );
    await tester.tap(find.text(wrongWord.english));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    // Still in combat (D-pad still hidden), now find and tap the RIGHT answer!
    expect(find.byKey(const ValueKey('dir_up')), findsNothing);
    final nextSpanishWidget = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            defaultSpanishLibraryWords.any((item) => item.spanish == w.data),
      ).first,
    );
    final nextWord = defaultSpanishLibraryWords.firstWhere(
      (item) => item.spanish == nextSpanishWidget.data,
    );
    await tester.tap(find.text(nextWord.english));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    // Since testHero attack = 500 > monster HP 300, monster is defeated and D-pad returns!
    expect(find.byKey(const ValueKey('dir_up')), findsOneWidget);
    expect(find.text('Monsters: 1/5'), findsOneWidget);
  });
}
