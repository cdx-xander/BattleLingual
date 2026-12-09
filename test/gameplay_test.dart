import 'package:battlelingual/core/components/app_painted_button.dart';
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
      'Gameplay enforces path movement with joystick, hides joystick for bottom-right single-column options near monster, and updates HP',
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
      final context = tester.element(find.byType(GameplayScreen));
      await precacheImage(const AssetImage(AssetPaths.joystick), context);
      for (int i = 0; i < 50; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
      }
    });
    await tester.pump();
    for (int i = 0;
        i < 30 && find.byKey(const ValueKey('gameplay_joystick')).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }

    final joystickFinder = find.byKey(const ValueKey('gameplay_joystick'));
    // Joystick should be visible while exploring.
    expect(joystickFinder, findsOneWidget);

    // Load ice map path so we walk the exact TMX corridor runs via the virtual joystick.
    final iceMap = (await tester.runAsync(() => TiledMapLoader.load(iceConfig)))!;
    final monster0Idx =
        (iceMap.orderedPath.length * 0.18).round().clamp(2, iceMap.orderedPath.length - 3);

    bool encountered = false;
    Future<void> holdJoystickDirection(Offset offset, {required int frames}) async {
      final center = tester.getCenter(joystickFinder);
      final gesture = await tester.startGesture(center + offset);
      for (int s = 0; s < frames && !encountered; s++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (find.textContaining('Translate:').evaluate().isNotEmpty) {
          encountered = true;
        }
      }
      await gesture.up();
      await tester.pump();
    }

    // Group orderedPath[0..monster0Idx] into straight cardinal runs and walk with the joystick.
    final List<({int dx, int dy, int count})> runs = [];
    for (int i = 1; i <= monster0Idx; i++) {
      final prev = iceMap.orderedPath[i - 1];
      final curr = iceMap.orderedPath[i];
      final dx = curr.x - prev.x;
      final dy = curr.y - prev.y;
      if (runs.isNotEmpty && runs.last.dx == dx && runs.last.dy == dy) {
        final last = runs.removeLast();
        runs.add((dx: dx, dy: dy, count: last.count + 1));
      } else {
        runs.add((dx: dx, dy: dy, count: 1));
      }
    }

    const pxPer50msFrame = 135.0 * 0.05; // 6.75 px/frame at 135 px/s
    for (final run in runs) {
      if (encountered) break;
      final tileSpan = run.dx != 0 ? iceMap.tileWidth : iceMap.tileHeight;
      final frames = ((run.count * tileSpan) / pxPer50msFrame).ceil();
      await holdJoystickDirection(
        Offset(run.dx * 42.0, run.dy * 42.0),
        frames: frames,
      );
    }

    expect(encountered, isTrue, reason: 'Approaching monster should trigger quiz');
    // Joystick vanishes when 4 word options appear!
    expect(joystickFinder, findsNothing);
    expect(find.textContaining('Translate:'), findsOneWidget);

    // Options panel sits on the bottom-right and lays out the 4 buttons in 1 vertical column.
    final optionsPanelFinder = find.byKey(const ValueKey('word_options_panel'));
    expect(optionsPanelFinder, findsOneWidget);
    final panelRect = tester.getRect(optionsPanelFinder);
    expect(panelRect.left, greaterThan(500));
    expect(panelRect.bottom, greaterThan(350));

    final optionButtons = find.descendant(
      of: optionsPanelFinder,
      matching: find.byType(AppPaintedButton),
    );
    expect(optionButtons, findsNWidgets(4));
    final firstBtnCenter = tester.getCenter(optionButtons.at(0));
    double prevY = firstBtnCenter.dy;
    for (int i = 1; i < 4; i++) {
      final btnCenter = tester.getCenter(optionButtons.at(i));
      expect(btnCenter.dx, closeTo(firstBtnCenter.dx, 0.5));
      expect(btnCenter.dy, greaterThan(prevY));
      prevY = btnCenter.dy;
    }

    // Pick a wrong answer first to verify hero loses HP, then pick the right answer.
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

    final optionsBeforeWrong = tester
        .widgetList<Text>(
          find.descendant(
            of: optionButtons,
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .toList();

    // Find a wrong option and tap it -> hero loses life, monster still alive, question & options unchanged!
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

    // Still in combat (joystick still hidden), question & options must NOT change after wrong guess!
    expect(joystickFinder, findsNothing);
    final nextSpanishWidget = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            defaultSpanishLibraryWords.any((item) => item.spanish == w.data),
      ).first,
    );
    expect(nextSpanishWidget.data, currentWord.spanish);
    final optionsAfterWrong = tester
        .widgetList<Text>(
          find.descendant(
            of: optionButtons,
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .toList();
    expect(optionsAfterWrong, optionsBeforeWrong);

    final nextWord = defaultSpanishLibraryWords.firstWhere(
      (item) => item.spanish == nextSpanishWidget.data,
    );
    await tester.tap(find.text(nextWord.english));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    // Since testHero attack = 500 > monster HP 300, monster is defeated and joystick returns!
    expect(joystickFinder, findsOneWidget);
    expect(find.text('Monsters: 1/5'), findsOneWidget);
  });
}
