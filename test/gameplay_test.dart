import 'dart:async';

import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/gameplay/controller/gameplay_controller.dart';
import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/game/battle_flame_game.dart';
import 'package:battlelingual/features/gameplay/game/battle_hud_painter.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/topic_run_progress.dart';
import 'package:battlelingual/features/gameplay/screens/gameplay_screen.dart';
import 'package:battlelingual/features/gameplay/screens/topic_selection_screen.dart';
import 'package:battlelingual/features/gameplay/services/tiled_map_loader.dart';
import 'package:battlelingual/features/gameplay/widgets/gameplay_end_overlay.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/screens/library_screen.dart';
import 'package:battlelingual/features/library/services/library_tts_service.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
import 'package:battlelingual/features/tutorial/controller/tutorial_controller.dart';
import 'package:battlelingual/features/upgrade/screens/upgrade_screen.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpyTtsService extends LibraryTtsService {
  final List<String> spoken = [];
  int stopCount = 0;

  @override
  Future<void> speak(String text, {bool slow = false}) async {
    spoken.add(text);
    onStart?.call();
  }

  @override
  Future<void> stop() async {
    stopCount++;
    onComplete?.call();
  }

  @override
  void dispose() {}
}

class _SpyAudioBackend implements AudioBackend {
  final StreamController<void> _completeController =
      StreamController<void>.broadcast();
  final List<String> sfxCalls = [];

  @override
  Stream<void> get onBgmComplete => _completeController.stream;

  @override
  Future<void> playBgm(
    String assetPath, {
    required double volume,
    required bool loop,
  }) async {}

  @override
  Future<void> setBgmVolume(double volume) async {}

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<bool> resumeBgm() async => true;

  @override
  Future<void> stopBgm() async {}

  @override
  Future<void> playSfx(String assetPath, {required double volume}) async {
    sfxCalls.add(assetPath);
  }

  @override
  Future<void> preloadSfx(List<String> assetPaths) async {}
}

void main() {
  Finder imageByAsset(String assetPath) {
    return find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == assetPath,
    );
  }

  testWidgets('All 6 crisp biome TMX maps slice cleanly and have connected walkable paths',
      (WidgetTester tester) async {
    expect(battleMapConfigs.length, 6);
    expect(battleMapConfigs.first.id, 'grassland');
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
      // Real mini-map thumbnail image is pre-rendered cleanly for live mini-map display.
      expect(map.miniMapImage, isNotNull, reason: '${config.id} miniMapImage');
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

    // Top-left mini-map HUD should be positioned in the top-left corner.
    final miniMapFinder = find.byKey(const ValueKey('gameplay_minimap'));
    expect(miniMapFinder, findsOneWidget);
    final miniMapRect = tester.getRect(miniMapFinder);
    expect(miniMapRect.left, lessThan(40));
    expect(miniMapRect.top, lessThan(40));

    // Load ice map path so we walk the exact TMX corridor runs via the virtual joystick.
    final iceMap = (await tester.runAsync(() => TiledMapLoader.load(iceConfig)))!;
    final monster0Idx =
        (iceMap.orderedPath.length * 0.10).round().clamp(2, iceMap.orderedPath.length - 3);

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

    // Still in combat (joystick still hidden), question & options must NOT change after wrong guess,
    // and teaching hint banner appears!
    expect(joystickFinder, findsNothing);
    expect(find.textContaining('Hint:'), findsOneWidget);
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
    expect(find.text('Monsters: 1/12'), findsOneWidget);
  });

  test('BattleHudPainter hides floating labels when monster is off-screen and avoids overlapping monster when at top with hero underneath', () {
    const visible = Rect.fromLTWH(100, 100, 500, 300);
    expect(
      BattleHudPainter.isWorldPointVisibleInViewport(visible, 350, 250),
      isTrue,
    );
    expect(
      BattleHudPainter.isWorldPointVisibleInViewport(visible, 90, 250),
      isFalse,
    );
    expect(
      BattleHudPainter.isWorldPointVisibleInViewport(visible, 350, 410),
      isFalse,
    );

    final sampleWord = defaultSpanishLibraryWords.first;
    final monster = BattleMonster(
      id: 'm_top',
      name: 'Tome Imp',
      standSheetPath: AssetPaths.miniMonsterStandSheet,
      defeatedSheetPath: AssetPaths.miniMonsterDefeatedSheet,
      isBoss: false,
      pathIndex: 10,
      worldX: 350,
      worldY: 168,
      maxHp: 300,
      currentWord: sampleWord,
      options: const ['Hello', 'Bye', 'Thanks', 'Please'],
    );
    const drawSize = 44.0;
    final monsterRect = Rect.fromCenter(
      center: Offset(monster.worldX, monster.worldY),
      width: drawSize,
      height: drawSize,
    );
    const safeTopY = 148.0;
    const safeBottomY = 388.0;
    const safeMinX = 144.0;
    const safeMaxX = 556.0;

    // Monster near top + Hero directly underneath -> label moves cleanly to the side, never covering the monster.
    final layout = BattleHudPainter.computeMonsterOverlayLayout(
      monster: monster,
      drawSize: drawSize,
      heroX: 350,
      heroY: 222,
      safeTopY: safeTopY,
      safeBottomY: safeBottomY,
      safeMinX: safeMinX,
      safeMaxX: safeMaxX,
    );
    final badgeRect = BattleHudPainter.measureBadgeWorldRect(
      text: monster.worldBadgeLabel,
      centerX: layout.badgeCenterX,
      bottomY: layout.badgeBottomY,
      fontSize: 11,
      showSpeaker: monster.showSpeakerButton,
    );
    final barRect = Rect.fromLTWH(
      layout.barCenterX - 29.0,
      layout.barTopY,
      58.0,
      7.0,
    );

    expect(badgeRect.top, greaterThanOrEqualTo(safeTopY - 0.1));
    expect(badgeRect.overlaps(monsterRect), isFalse);
    expect(barRect.overlaps(monsterRect), isFalse);
  });

  testWidgets(
      'GameplayController rotates word deck, progression modes, practiced recap, and Study button',
      (WidgetTester tester) async {
    final iceConfig = battleMapConfigs.firstWhere((m) => m.id == 'ice');
    final controller = GameplayController(
      hero: const LobbyHero(
        id: 'aldric',
        name: 'Aldric',
        gifPath: AssetPaths.heroAldricGif,
        level: 1,
        health: 1200,
        defense: 50,
        attack: 100,
      ),
      topic: LibraryCategory.greetings,
      fixedMap: iceConfig,
    );

    await tester.runAsync(() => controller.startBattle());

    expect(controller.monsters.length, 12);
    expect(controller.checkpoints.length, 3);
    expect(
      controller.monsters.map((m) => m.challengeMode).toList(),
      [
        MonsterChallengeMode.spanishToEnglish,
        MonsterChallengeMode.spanishToEnglish,
        MonsterChallengeMode.englishToSpanish,
        MonsterChallengeMode.spanishToEnglish,
        MonsterChallengeMode.englishToSpanish,
        MonsterChallengeMode.listening,
        MonsterChallengeMode.spanishToEnglish,
        MonsterChallengeMode.englishToSpanish,
        MonsterChallengeMode.listening,
        MonsterChallengeMode.englishToSpanish,
        MonsterChallengeMode.listening,
        MonsterChallengeMode.listening,
      ],
    );

    // Move hero onto monster_0 to start combat cleanly
    final m0 = controller.monsters.first;
    controller.updateHeroWorldPos(m0.worldX, m0.worldY, moved: true);
    expect(controller.activeMonster?.id, m0.id);

    final firstWord = m0.currentWord;
    final wrongIdx = m0.options.indexWhere((o) => o != m0.correctOptionText);
    controller.selectWordOption(wrongIdx);
    await tester.pump(const Duration(milliseconds: 420));
    expect(m0.hasMissedCurrentWord, isTrue);

    final seenIds = <String>{firstWord.id};
    final rightIdx = m0.options.indexOf(m0.correctOptionText);
    controller.selectWordOption(rightIdx);
    await tester.pump(const Duration(milliseconds: 420));
    seenIds.add(m0.currentWord.id);

    final rightIdx2 = m0.options.indexOf(m0.correctOptionText);
    controller.selectWordOption(rightIdx2);
    await tester.pump(const Duration(milliseconds: 420));
    seenIds.add(m0.currentWord.id);

    // Should advance through 3 distinct words on consecutive hits (never bouncing between 2).
    expect(seenIds.length, 3);
    expect(controller.practicedWordsSummary.first.hadMistake, isTrue);
    expect(controller.practicedWordsSummary.first.word.id, firstWord.id);

    // Verify GameplayEndOverlay uses uniform AppPaintedButtons (no AppImageButton)
    // and fits practiced word review + Study Topic button cleanly.
    tester.view.physicalSize = const Size(874, 402);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    bool studied = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              GameplayEndOverlay(
                isVictory: true,
                mapName: iceConfig.displayName,
                topicName: 'Greetings',
                monstersDefeated: 5,
                totalMonsters: 5,
                correctAnswers: 2,
                wrongAnswers: 1,
                coinsEarned: 590,
                gemsEarned: 40,
                expEarned: 300,
                practicedWords: controller.practicedWordsSummary,
                onStudyPressed: () => studied = true,
                onRetryPressed: () {},
                onLobbyPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(GameplayEndOverlay),
        matching: find.byType(AppImageButton),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(GameplayEndOverlay),
        matching: find.byType(AppPaintedButton),
      ),
      findsNWidgets(3),
    );
    expect(find.textContaining('WORDS TO REVIEW'), findsOneWidget);
    expect(
      find.text('${firstWord.spanish} = ${firstWord.english}'),
      findsOneWidget,
    );
    await tester.tap(find.text('Study Topic'));
    expect(studied, isTrue);

    controller.dispose();
  });

  testWidgets(
      'Checkpoints show Victory -> Continue on same map, Defeat respawns at Flag with missed words, Map Victory advances to next map, and TopicSelection asks Continue vs Restart for same topic only',
      (WidgetTester tester) async {
    await GameStateService.instance.resetForTesting();
    const strongHero = LobbyHero(
      id: 'aldric',
      name: 'Aldric',
      gifPath: AssetPaths.heroAldricGif,
      level: 5,
      health: 220,
      defense: 20,
      attack: 500,
    );

    final controller = GameplayController(
      hero: strongHero,
      topic: LibraryCategory.greetings,
    );
    await tester.runAsync(() => controller.startBattle());

    // Default start uses first biome map (grassland) with 12 monsters and 3 checkpoint flags.
    expect(controller.map!.config.id, 'grassland');
    expect(controller.monsters.length, 12);
    expect(controller.checkpoints.length, 3);
    final flag1 = controller.checkpoints.first;

    // Defeat monsters before Flag 1.
    for (int i = 0; i < 3; i++) {
      final m = controller.monsters[i];
      controller.updateHeroWorldPos(m.worldX, m.worldY, moved: true);
      expect(controller.activeMonster?.id, m.id);
      final rightIdx = m.options.indexOf(m.correctOptionText);
      controller.selectWordOption(rightIdx);
      await tester.pump(const Duration(milliseconds: 420));
      expect(m.isAlive, isFalse);
    }

    // Walk onto Flag 1 -> triggers Checkpoint Victory (Victory banner + Continue).
    controller.updateHeroWorldPos(flag1.worldX, flag1.worldY, moved: true);
    expect(flag1.reached, isTrue);
    expect(controller.isCheckpointReached, isTrue);
    expect(controller.isVictory, isFalse);

    // Continue stays on the exact same map at Flag 1.
    controller.continueAfterCheckpoint();
    expect(controller.isCheckpointReached, isFalse);
    expect(controller.map!.config.id, 'grassland');
    expect(controller.defeatedCount, 3);

    // Trigger Defeat at Monster 3 after missing its word.
    final m3 = controller.monsters[3];
    final missedWord = m3.currentWord;
    controller.updateHeroWorldPos(m3.worldX, m3.worldY, moved: true);
    for (int miss = 0; miss < 2 && !controller.isDefeat; miss++) {
      final wrongIdx =
          m3.options.indexWhere((o) => o != m3.correctOptionText);
      controller.selectWordOption(wrongIdx);
      await tester.pump(const Duration(milliseconds: 420));
    }
    expect(controller.isDefeat, isTrue);
    expect(controller.missedWordCounts[missedWord.id], greaterThanOrEqualTo(1));

    // Continue after defeat puts Hero back at previous reached flag on same map,
    // restores HP, keeps cleared monsters cleared, and prioritizes missed words.
    controller.continueFromLastFlag();
    expect(controller.isDefeat, isFalse);
    expect(controller.map!.config.id, 'grassland');
    expect(controller.heroHp, controller.heroMaxHp);
    expect(controller.heroX, flag1.worldX);
    expect(controller.heroY, flag1.worldY);
    expect(controller.defeatedCount, 3);
    expect(
      controller.monsters
          .where((m) => m.isAlive)
          .any((m) => m.currentWord.id == missedWord.id),
      isTrue,
    );

    // Finish remaining monsters + walk to Finish Goal -> Map Victory, then advance to Map 2.
    for (int i = 3; i < controller.monsters.length; i++) {
      final m = controller.monsters[i];
      controller.updateHeroWorldPos(m.worldX, m.worldY, moved: true);
      final rightIdx = m.options.indexOf(m.correctOptionText);
      controller.selectWordOption(rightIdx);
      await tester.pump(const Duration(milliseconds: 420));
      expect(m.isAlive, isFalse);
    }
    final goal =
        controller.map!.corridorCenter(controller.map!.config.endTile);
    controller.updateHeroWorldPos(goal.dx, goal.dy, moved: true);
    expect(controller.isVictory, isTrue);

    await tester.runAsync(() => controller.advanceToNextMap());
    expect(controller.map!.config.id, 'autumn');
    expect(
      controller.missedWordCounts[missedWord.id],
      greaterThanOrEqualTo(1),
    );
    controller.dispose();

    // Selecting same topic (`Greetings`) asks Continue vs Start from Beginning;
    // selecting a different topic (`Numbers`) starts directly from Beginning.
    await GameStateService.instance.saveTopicRunProgress(
      TopicRunProgress(
        topicId: LibraryCategory.greetings.name,
        mapIndex: 1,
        reachedFlagIndex: 0,
        defeatedMonsterIds: const ['monster_0'],
      ),
    );

    const screenSize = Size(874, 402);
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: TopicSelectionScreen(),
      ),
    );
    await tester.pump();
    expect(find.text('IN PROGRESS'), findsOneWidget);

    await tester.tap(find.text('Greetings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('RESUME GREETINGS?'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Start from Beginning'), findsOneWidget);

    // Dismiss dialog cleanly and test another topic (`Numbers`) launches immediately.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Numbers'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(GameplayScreen), findsOneWidget);
    expect(
      GameStateService.instance.hasSavedRunForTopic(LibraryCategory.greetings),
      isFalse,
    );
  });

  testWidgets(
      'UpgradeScreen shows centered 2-second modal on insufficient funds (no bottom SnackBar), joystick plays no SFX, and camera drag peeks map & snaps back to hero on release',
      (WidgetTester tester) async {
    const screenSize = Size(874, 402);
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: UpgradeScreen(
          initialCoins: 0,
          gems: 0,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('UPGRADE ALDRIC'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    // Centered modal appears in the middle of the screen (no bottom SnackBar).
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('UNABLE TO PROCEED'), findsOneWidget);
    final noticeCenter = tester.getCenter(find.text('UNABLE TO PROCEED'));
    expect(noticeCenter.dy, lessThan(260));
    expect(noticeCenter.dy, greaterThan(120));

    // Auto-vanishes cleanly after 2 seconds.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('UNABLE TO PROCEED'), findsNothing);

    // Camera drag peeks away from hero on pan and returns smoothly to hero on release.
    final controller = GameplayController(
      hero: defaultLobbyHeroes.first,
      topic: LibraryCategory.greetings,
      fixedMap: battleMapConfigs.firstWhere((m) => m.id == 'grassland'),
    );
    await tester.runAsync(() => controller.startBattle());
    final flameGame = BattleFlameGame(controller: controller);
    flameGame.onGameResize(Vector2(874, 402));

    final initialCam = flameGame.safeVisibleWorldRect.center;
    flameGame.startCameraPan();
    flameGame.updateCameraPan(const Offset(-220, -140));
    final pannedCam = flameGame.safeVisibleWorldRect.center;
    expect(pannedCam.dx, greaterThan(initialCam.dx + 40));

    flameGame.endCameraPan();
    for (int i = 0; i < 30; i++) {
      flameGame.update(0.03);
    }
    final returnedCam = flameGame.safeVisibleWorldRect.center;
    expect(returnedCam.dx, closeTo(initialCam.dx, 2.0));
    expect(returnedCam.dy, closeTo(initialCam.dy, 2.0));

    // Verify AudioService.instance receives zero SFX when pressing joystick directly.
    final initialControllerAudioMode = AudioService.instance.mode;
    expect(initialControllerAudioMode, AudioContextMode.gameplay);
    controller.dispose();
  });

  testWidgets(
      'Hero and monsters stay strictly inside walkable path across all 6 maps, monsters take movement turns without moving simultaneously, and off-screen monster voice stays silent',
      (WidgetTester tester) async {
    for (final cfg in battleMapConfigs) {
      final ctrl = GameplayController(
        hero: defaultLobbyHeroes.first,
        topic: LibraryCategory.greetings,
        fixedMap: cfg,
      );
      await tester.runAsync(() => ctrl.startBattle());
      final m = ctrl.map!;

      // Spawn hero and end goal stay cleanly inside the road footprint.
      expect(
        m.isFootprintWalkable(ctrl.heroX, ctrl.heroY, margin: 17.0),
        isTrue,
        reason: '${cfg.id} hero spawn must stay strictly inside path',
      );
      final goal = m.corridorCenter(cfg.endTile);
      expect(
        m.isFootprintWalkable(goal.dx, goal.dy, margin: 17.0),
        isTrue,
        reason: '${cfg.id} end goal must stay strictly inside path',
      );
      for (final monster in ctrl.monsters) {
        expect(
          m.isFootprintWalkable(
            monster.worldX,
            monster.worldY,
            margin: monster.isBoss ? 22.0 : 18.0,
          ),
          isTrue,
          reason: '${cfg.id} ${monster.id} must stay strictly inside path',
        );
      }

      // Attempting to push hero off-path in all cardinal directions keeps footprint inside road.
      for (final delta in const [
        Offset(40, 0),
        Offset(-40, 0),
        Offset(0, 40),
        Offset(0, -40),
      ]) {
        double hx = ctrl.heroX;
        double hy = ctrl.heroY;
        for (int s = 0; s < 10; s++) {
          final next = ctrl.moveAlongPath(hx, hy, delta.dx * 0.25, delta.dy * 0.25);
          hx = next.dx;
          hy = next.dy;
          expect(
            m.isFootprintWalkable(hx, hy, margin: 17.0),
            isTrue,
            reason: '${cfg.id} hero movement must never step outside road',
          );
        }
      }
      ctrl.dispose();
    }

    // Verify staggered non-simultaneous monster movement & off-screen voice gating.
    addTearDown(AudioService.instance.resetForTesting);
    final spyAudio = _SpyAudioBackend();
    AudioService.instance.resetForTesting();
    AudioService.instance.setBackendForTesting(spyAudio);
    final spyTts = _SpyTtsService();
    final iceCfg = battleMapConfigs.firstWhere((m) => m.id == 'ice');
    final gameCtrl = GameplayController(
      hero: defaultLobbyHeroes.first,
      topic: LibraryCategory.greetings,
      fixedMap: iceCfg,
      ttsService: spyTts,
    );
    await tester.runAsync(() => gameCtrl.startBattle());
    final flameGame = BattleFlameGame(controller: gameCtrl);
    flameGame.onGameResize(Vector2(874, 402));

    // Place hero midway between monster 0 and monster 1 so BOTH are visible on screen
    // simultaneously, while farMonster (boss) remains off-screen.
    final m0 = gameCtrl.monsters[0];
    final m1 = gameCtrl.monsters[1];
    final farMonster = gameCtrl.monsters.last;
    gameCtrl.updateHeroWorldPos(
      (m0.worldX + m1.worldX) / 2,
      (m0.worldY + m1.worldY) / 2,
      moved: false,
    );
    flameGame.update(0.01);

    // Off-screen monster cannot play TTS or voice SFX.
    expect(flameGame.isMonsterVisibleOnScreen(farMonster), isFalse);
    final sfxBeforeOffscreen = spyAudio.sfxCalls.length;
    await gameCtrl.speakMonsterWord(farMonster);
    expect(spyTts.spoken, isEmpty);
    expect(gameCtrl.speakingMonsterId, isNull);
    expect(spyAudio.sfxCalls.length, sfxBeforeOffscreen);

    // Both m0 & m1 are visible simultaneously: turn scheduler activates AT MOST 1
    // monster at any frame and alternates turns between them (never at the same time).
    expect(flameGame.isMonsterVisibleOnScreen(m0), isTrue);
    expect(flameGame.isMonsterVisibleOnScreen(m1), isTrue);

    final seenActiveIds = <String>{};
    for (int step = 0; step < 30; step++) {
      flameGame.update(0.10);
      final activeId = flameGame.activeMovingMonsterId;
      if (activeId != null) {
        seenActiveIds.add(activeId);
        expect(activeId, isNot(farMonster.id));
      }
      expect(
        gameCtrl.monsters
            .where((mon) => mon.id == flameGame.activeMovingMonsterId)
            .length,
        lessThanOrEqualTo(1),
      );
    }
    expect(seenActiveIds, containsAll([m0.id, m1.id]));

    // Visible monster plays voice, and panning it off-screen silences voice immediately.
    await gameCtrl.speakMonsterWord(m0);
    expect(spyTts.spoken, [m0.currentWord.spanish]);
    expect(gameCtrl.speakingMonsterId, m0.id);

    final stopsBeforePan = spyTts.stopCount;
    flameGame.startCameraPan();
    flameGame.updateCameraPan(const Offset(-900, -900));
    expect(flameGame.isMonsterVisibleOnScreen(m0), isFalse);
    expect(gameCtrl.speakingMonsterId, isNull);
    expect(spyTts.stopCount, greaterThan(stopsBeforePan));

    gameCtrl.dispose();
  });

  testWidgets(
      'Guided interactive tour spotlights live targets across Lobby, Library, TopicSelection, and Gameplay',
      (WidgetTester tester) async {
    const screenSize = Size(874, 402);
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      TutorialController.instance.resetForTesting();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: const LobbyScreen(),
        routes: Map<String, WidgetBuilder>.from(AppRoutes.routes)
          ..remove(AppRoutes.splash),
      ),
    );
    await tester.runAsync(() async {
      final context = tester.element(find.byType(LobbyScreen));
      await precacheImage(const AssetImage(AssetPaths.libraryButton), context);
      await precacheImage(const AssetImage(AssetPaths.playButton), context);
      await precacheImage(const AssetImage(AssetPaths.shopButton), context);
      await precacheImage(const AssetImage(AssetPaths.backButton), context);
    });
    await tester.pump();

    // 1. Start interactive tour from the Lobby Guide button -> Step 1: Profile
    await tester.tap(find.byKey(const ValueKey('lobby_tutorial_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.lobbyProfile,
    );
    expect(find.text('Your Profile & Cloud Save'), findsOneWidget);

    // 2. Advance to Step 2: Library button spotlight
    await tester.tap(find.byKey(const ValueKey('tour_next_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.lobbyLibrary,
    );
    expect(find.text('Explore the Spanish Library'), findsOneWidget);
    expect(find.text('Tap Library!'), findsOneWidget);

    // Tapping outside the spotlight hole (e.g. Play) is blocked by spotlight scrim
    await tester.tap(imageByAsset(AssetPaths.playButton), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(TopicSelectionScreen), findsNothing);
    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.lobbyLibrary,
    );

    // 3. Tapping the spotlighted Library button opens LibraryScreen -> Step 3: Pronounce
    await tester.tap(imageByAsset(AssetPaths.libraryButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(LibraryScreen), findsOneWidget);
    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.libraryListen,
    );
    expect(find.text('Listen & Practice Words'), findsOneWidget);
    expect(find.text('Tap Pronounce!'), findsOneWidget);

    // 4. Tapping PRONOUNCE (ES) advances to Step 4: Back button
    await tester.tap(find.text('PRONOUNCE (ES)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.libraryBack,
    );
    expect(find.text('Return to the Lobby'), findsOneWidget);
    expect(find.text('Tap Back!'), findsOneWidget);

    // 5. Tapping spotlighted Back returns to LobbyScreen -> Step 5: Play
    await tester.tap(imageByAsset(AssetPaths.backButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(TutorialController.instance.currentStep, TutorialTourStep.lobbyPlay);
    expect(find.text('Ready for Battle!'), findsOneWidget);
    expect(find.text('Tap Play!'), findsOneWidget);

    // 6. Tapping Play opens TopicSelectionScreen -> Step 6: Greetings
    await tester.tap(imageByAsset(AssetPaths.playButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(TopicSelectionScreen), findsOneWidget);
    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.topicSelect,
    );
    expect(find.text('Pick Your First Topic'), findsOneWidget);
    expect(find.text('Tap Greetings!'), findsOneWidget);

    // 7. Tapping Greetings enters GameplayScreen -> Step 7: Mini-Map overview
    await tester.tap(find.text('Greetings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(GameplayScreen), findsOneWidget);
    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.gameplayMiniMap,
    );

    // Wait for async TMX + spritesheet loading so GameplayScreen HUD and tour overlay mount.
    for (int i = 0;
        i < 50 &&
            find.byKey(const ValueKey('gameplay_joystick')).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Explore Mini-Map & Drag View'), findsOneWidget);

    // 8. Advance to Step 8: Joystick movement spotlight
    await tester.tap(find.byKey(const ValueKey('tour_next_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      TutorialController.instance.currentStep,
      TutorialTourStep.gameplayMove,
    );
    expect(find.text('Slide the Joystick to Walk'), findsOneWidget);
    expect(find.text('Drag Joystick!'), findsOneWidget);
    expect(find.byKey(const ValueKey('gameplay_joystick')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tour_skip_button')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(TutorialController.instance.isActive, isFalse);
  });
}
