import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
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

  testWidgets(
      'Lobby displays hero GIF with 20% top and 10% bottom gap, switches via arrows, and upgrades centered hero in UpgradeScreen',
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

    // Precache single-frame PNG buttons so they have resolved dimensions for hit testing.
    await tester.runAsync(() async {
      final context = tester.element(find.byType(LobbyScreen));
      await precacheImage(const AssetImage(AssetPaths.arrowLeft), context);
      await precacheImage(const AssetImage(AssetPaths.arrowRight), context);
      await precacheImage(const AssetImage(AssetPaths.upgradeButton), context);
      await precacheImage(const AssetImage(AssetPaths.backButton), context);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Verify initial hero is Aldric with its standing GIF.
    expect(find.text('Aldric'), findsOneWidget);
    expect(find.text('Lv. 1'), findsOneWidget);
    expect(find.text('Health  850'), findsOneWidget);
    expect(find.text('12,500'), findsOneWidget);

    final aldricGif = imageByAsset(AssetPaths.heroAldricGif);
    expect(aldricGif, findsOneWidget);

    // Verify hero container has 20% top gap and 10% bottom gap (70% height).
    final aldricRect = tester.getRect(aldricGif);
    expect(aldricRect.top, closeTo(screenSize.height * 0.20, 0.5));
    expect(
      screenSize.height - aldricRect.bottom,
      closeTo(screenSize.height * 0.10, 0.5),
    );
    expect(aldricRect.center.dx, closeTo(screenSize.width / 2, 0.5));

    // Tap UPGRADE while Aldric is in the center -> opens UpgradeScreen for Aldric.
    final upgradeButton = imageByAsset(AssetPaths.upgradeButton);
    expect(upgradeButton, findsOneWidget);
    await tester.tap(upgradeButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(UpgradeScreen), findsOneWidget);
    expect(find.text('HERO UPGRADE'), findsOneWidget);
    expect(find.text('UPGRADE ALDRIC'), findsOneWidget);
    expect(find.text('Lv. 1/10'), findsOneWidget);

    // Tap UPGRADE ALDRIC inside UpgradeScreen.
    await tester.tap(find.text('UPGRADE ALDRIC'));
    await tester.pump();

    expect(find.text('Lv. 2/10'), findsOneWidget);
    expect(find.text('885'), findsOneWidget);
    expect(find.text('128'), findsOneWidget);
    expect(find.text('188'), findsOneWidget);
    expect(find.text('12,250'), findsOneWidget);

    // Tap back button to return to LobbyScreen with updated Aldric & coins.
    final backButton = imageByAsset(AssetPaths.backButton);
    expect(backButton, findsOneWidget);
    await tester.tap(backButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(UpgradeScreen), findsNothing);
    expect(find.text('Aldric'), findsOneWidget);
    expect(find.text('Lv. 2'), findsOneWidget);
    expect(find.text('Health  885'), findsOneWidget);
    expect(find.text('12,250'), findsOneWidget);

    // Tap right arrow to switch to Darius (still Lv. 1).
    final rightArrow = imageByAsset(AssetPaths.arrowRight);
    expect(rightArrow, findsOneWidget);
    await tester.tap(rightArrow);
    await tester.pump();

    expect(find.text('Darius'), findsOneWidget);
    expect(find.text('Lv. 1'), findsOneWidget);
    expect(find.text('Health  720'), findsOneWidget);
    final dariusGif = imageByAsset(AssetPaths.heroDariusGif);
    expect(dariusGif, findsOneWidget);

    final dariusRect = tester.getRect(dariusGif);
    expect(dariusRect.top, closeTo(screenSize.height * 0.20, 0.5));
    expect(
      screenSize.height - dariusRect.bottom,
      closeTo(screenSize.height * 0.10, 0.5),
    );
    expect(dariusRect.center.dx, closeTo(screenSize.width / 2, 0.5));

    // Tap UPGRADE while Darius is in the center -> opens UpgradeScreen for Darius.
    await tester.tap(upgradeButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(UpgradeScreen), findsOneWidget);
    expect(find.text('UPGRADE DARIUS'), findsOneWidget);
    await tester.tap(find.text('UPGRADE DARIUS'));
    await tester.pump();

    expect(find.text('Lv. 2/10'), findsOneWidget);
    expect(find.text('12,000'), findsOneWidget);

    await tester.tap(backButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.text('Darius'), findsOneWidget);
    expect(find.text('Lv. 2'), findsOneWidget);
    expect(find.text('Health  755'), findsOneWidget);
    expect(find.text('12,000'), findsOneWidget);

    // Tap left arrow to switch back to Aldric and confirm Lv. 2 persisted.
    final leftArrow = imageByAsset(AssetPaths.arrowLeft);
    await tester.tap(leftArrow);
    await tester.pump();
    expect(find.text('Aldric'), findsOneWidget);
    expect(find.text('Lv. 2'), findsOneWidget);
    expect(find.text('Health  885'), findsOneWidget);

    // Cycle forward through all remaining registered heroes (Darius -> Elara -> Lyra -> Ryo -> Scarlet -> Serphine -> Aldric).
    for (final expected in [
      ('Darius', AssetPaths.heroDariusGif),
      ('Elara', AssetPaths.heroElaraGif),
      ('Lyra', AssetPaths.heroLyraGif),
      ('Ryo', AssetPaths.heroRyoGif),
      ('Scarlet', AssetPaths.heroRavenGif),
      ('Serphine', AssetPaths.heroSeraphineGif),
      ('Aldric', AssetPaths.heroAldricGif),
    ]) {
      await tester.tap(rightArrow);
      await tester.pump();
      expect(find.text(expected.$1), findsOneWidget);
      expect(imageByAsset(expected.$2), findsOneWidget);
    }
  });
}
