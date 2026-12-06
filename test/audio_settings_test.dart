import 'dart:async';

import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/screens/gameplay_screen.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/screens/library_screen.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
import 'package:battlelingual/features/settings/widgets/settings_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpyAudioBackend implements AudioBackend {
  final StreamController<void> _completeController =
      StreamController<void>.broadcast();

  final List<String> sfxCalls = [];
  final List<({String path, double volume, bool loop})> bgmCalls = [];
  final List<double> volumeUpdates = [];
  int stopCalls = 0;

  @override
  Stream<void> get onBgmComplete => _completeController.stream;

  void emitTrackCompleted() {
    _completeController.add(null);
  }

  @override
  Future<void> playBgm(
    String assetPath, {
    required double volume,
    required bool loop,
  }) async {
    bgmCalls.add((path: assetPath, volume: volume, loop: loop));
  }

  @override
  Future<void> playSfx(String assetPath, {required double volume}) async {
    sfxCalls.add(assetPath);
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    volumeUpdates.add(volume);
  }

  @override
  Future<void> stopBgm() async {
    stopCalls++;
  }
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

  late _SpyAudioBackend spyBackend;

  setUp(() {
    spyBackend = _SpyAudioBackend();
    AudioService.instance.resetForTesting();
    AudioService.instance.setBackendForTesting(spyBackend);
  });

  testWidgets(
      'Lobby uses toggle_001/002 and select_007 SFX, loops BGM playlist, and opens audio-only Settings modal',
      (WidgetTester tester) async {
    const screenSize = Size(874, 402);
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: LobbyScreen(),
      ),
    );

    await tester.runAsync(() async {
      final context = tester.element(find.byType(LobbyScreen));
      await precacheImage(const AssetImage(AssetPaths.arrowLeft), context);
      await precacheImage(const AssetImage(AssetPaths.arrowRight), context);
      await precacheImage(const AssetImage(AssetPaths.settingsButton), context);
    });
    await tester.pump();

    // Lobby starts BGM playlist with New Sunrise.
    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicNewSunrise);
    expect(spyBackend.bgmCalls.last.loop, isFalse);

    // Completing tracks loops New Sunrise -> Town Theme -> Tad Unexplored -> New Sunrise.
    spyBackend.emitTrackCompleted();
    await tester.pump();
    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicTownTheme);

    spyBackend.emitTrackCompleted();
    await tester.pump();
    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicTadUnexplored);

    spyBackend.emitTrackCompleted();
    await tester.pump();
    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicNewSunrise);

    // Left/right hero switch buttons trigger toggle_001 and toggle_002.
    await tester.tap(imageByAsset(AssetPaths.arrowLeft));
    await tester.pump();
    expect(spyBackend.sfxCalls.last, AssetPaths.sfxToggleLeft);

    await tester.tap(imageByAsset(AssetPaths.arrowRight));
    await tester.pump();
    expect(spyBackend.sfxCalls.last, AssetPaths.sfxToggleRight);

    // Settings button triggers select_007 and opens SettingsModal in-place (not a separate screen).
    await tester.tap(imageByAsset(AssetPaths.settingsButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(spyBackend.sfxCalls.last, AssetPaths.sfxSelect);
    expect(find.byType(SettingsModal), findsOneWidget);
    expect(find.byType(LobbyScreen), findsOneWidget);

    // In Lobby, only audio settings are shown (no Restart/Library/Lobby asset buttons).
    expect(find.byKey(const ValueKey('settings_restart_btn')), findsNothing);
    expect(find.byKey(const ValueKey('settings_library_btn')), findsNothing);
    expect(find.byKey(const ValueKey('settings_lobby_btn')), findsNothing);

    // Uncheck Town Theme in SettingsModal so loop skips it.
    final checkboxes = find.byType(Checkbox);
    expect(checkboxes, findsNWidgets(3));
    await tester.tap(checkboxes.at(1)); // Town Theme
    await tester.pump();
    expect(AudioService.instance.isTrackEnabled('town_theme'), isFalse);

    // From New Sunrise, completion should skip Town Theme and jump to Tad Unexplored.
    spyBackend.emitTrackCompleted();
    await tester.pump();
    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicTadUnexplored);

    // Selecting "PLAY" on New Sunrise switches immediately to New Sunrise.
    await tester.tap(find.text('PLAY').first);
    await tester.pump();
    expect(spyBackend.sfxCalls.last, AssetPaths.sfxSelect);
    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicNewSunrise);

    // Close modal.
    await tester.tap(find.byKey(const ValueKey('settings_close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(SettingsModal), findsNothing);
  });

  testWidgets(
      'Gameplay uses Forest Ambience and in-game Settings shows only Ambience/SFX, session info, asset buttons, and opens selected Library topic',
      (WidgetTester tester) async {
    const screenSize = Size(874, 402);
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final testMap = battleMapConfigs.first;
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoutes.library: (_) => const LibraryScreen(),
        },
        home: GameplayScreen(
          topic: LibraryCategory.animals,
          fixedMap: testMap,
        ),
      ),
    );

    await tester.runAsync(() async {
      final context = tester.element(find.byType(GameplayScreen));
      await precacheImage(const AssetImage(AssetPaths.settingsButton), context);
      await precacheImage(const AssetImage(AssetPaths.retryButton), context);
      await precacheImage(const AssetImage(AssetPaths.libraryButton), context);
      await precacheImage(const AssetImage(AssetPaths.lobbyButton), context);
      await precacheImage(const AssetImage(AssetPaths.coinIcon), context);
      await precacheImage(const AssetImage(AssetPaths.gemIcon), context);
      await precacheImage(const AssetImage(AssetPaths.expIcon), context);
      for (int i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
      }
    });
    await tester.pump();
    for (int i = 0; i < 20 && imageByAsset(AssetPaths.settingsButton).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }

    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicForestAmbience);
    expect(spyBackend.bgmCalls.last.loop, isTrue);

    // Adjusting Game Ambience volume updates backend volume live.
    await AudioService.instance.setGameplayAmbienceVolume(0.35);
    expect(spyBackend.volumeUpdates.last, closeTo(0.35, 0.001));

    // Open in-game Settings modal.
    await tester.tap(imageByAsset(AssetPaths.settingsButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(SettingsModal), findsOneWidget);

    // In-game settings show Game Ambience and SFX only (not Lobby Music / 3-track loop).
    expect(find.text('Game Ambience'), findsOneWidget);
    expect(find.text('Sound Effects (SFX)'), findsOneWidget);
    expect(find.text('Lobby Music'), findsNothing);
    expect(find.text('LOBBY MUSIC LOOP'), findsNothing);
    expect(find.text('New Sunrise'), findsNothing);
    expect(find.text('Town Theme'), findsNothing);
    expect(find.text('Tad Unexplored'), findsNothing);

    // Session info shows Map Name, Selected Topic, Monsters Killed, and Completion Reward.
    expect(find.text(testMap.displayName), findsOneWidget);
    expect(
      find.text(
        '${LibraryCategory.animals.label} (${LibraryCategory.animals.spanishTitle})',
      ),
      findsOneWidget,
    );
    expect(find.text('0 / 5'), findsOneWidget);
    expect(find.text('+590'), findsOneWidget);
    expect(find.text('+40'), findsOneWidget);
    expect(find.text('+300 EXP'), findsOneWidget);
    expect(imageByAsset(AssetPaths.coinIcon), findsOneWidget);
    expect(imageByAsset(AssetPaths.gemIcon), findsOneWidget);
    expect(imageByAsset(AssetPaths.expIcon), findsOneWidget);

    // Uses image button assets for Restart, Library, and Lobby.
    expect(find.byKey(const ValueKey('settings_restart_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_library_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_lobby_btn')), findsOneWidget);

    // Tapping Library asset button opens LibraryScreen pre-selected to Animals!
    await tester.tap(find.byKey(const ValueKey('settings_library_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(LibraryScreen), findsOneWidget);
    final libraryWidget =
        tester.widget<LibraryScreen>(find.byType(LibraryScreen));
    expect(libraryWidget.initialCategory, LibraryCategory.animals);
    final firstAnimalWord = defaultSpanishLibraryWords.firstWhere(
      (item) => item.category == LibraryCategory.animals,
    );
    expect(find.text(firstAnimalWord.spanish), findsAtLeastNWidgets(1));

    // Popping everything disposes GameplayScreen and resumes Lobby music.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(spyBackend.bgmCalls.last.path, AssetPaths.musicNewSunrise);
  });
}
