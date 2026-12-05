import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
import 'package:battlelingual/features/looby/widgets/lobby_hero_sprite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Lobby displays sliced standing hero with 20% top and 10% bottom gap and switches via arrows',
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
        home: Scaffold(
          body: LobbyScreen(),
        ),
      ),
    );

    // Let asset images and sprite sheets finish loading.
    await tester.runAsync(() async {
      final context = tester.element(find.byType(LobbyScreen));
      await precacheImage(const AssetImage(AssetPaths.arrowLeft), context);
      await precacheImage(const AssetImage(AssetPaths.arrowRight), context);
      await LobbyHeroSprite.preload(AssetPaths.heroAldricStanding);
      await LobbyHeroSprite.preload(AssetPaths.heroDariusStanding);
    });
    await tester.pump();

    // Verify initial hero is Aldric.
    expect(find.text('Aldric'), findsOneWidget);
    expect(find.byType(LobbyHeroSprite), findsOneWidget);

    // Verify hero container has 20% top gap and 10% bottom gap (70% height).
    final spriteRect = tester.getRect(find.byType(LobbyHeroSprite));
    expect(spriteRect.top, closeTo(screenSize.height * 0.20, 0.5));
    expect(
      screenSize.height - spriteRect.bottom,
      closeTo(screenSize.height * 0.10, 0.5),
    );
    expect(spriteRect.center.dx, closeTo(screenSize.width / 2, 0.5));
    // Verify Aldric cell aspect ratio (1536/6 = 256, 888/2 = 444).
    expect(spriteRect.width / spriteRect.height, closeTo(256 / 444, 0.01));

    // Tap right arrow to switch to Darius.
    final rightArrow = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == AssetPaths.arrowRight,
    );
    expect(rightArrow, findsOneWidget);
    await tester.tap(rightArrow);
    await tester.pump();

    expect(find.text('Darius'), findsOneWidget);
    final dariusRect = tester.getRect(find.byType(LobbyHeroSprite));
    expect(dariusRect.top, closeTo(screenSize.height * 0.20, 0.5));
    expect(
      screenSize.height - dariusRect.bottom,
      closeTo(screenSize.height * 0.10, 0.5),
    );
    // Verify Darius cell aspect ratio (1656/6 = 276, 884/2 = 442).
    expect(dariusRect.width / dariusRect.height, closeTo(276 / 442, 0.01));

    // Tap left arrow to switch back to Aldric.
    final leftArrow = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == AssetPaths.arrowLeft,
    );
    expect(leftArrow, findsOneWidget);
    await tester.tap(leftArrow);
    await tester.pump();

    expect(find.text('Aldric'), findsOneWidget);

    // Tap left arrow again to verify wrap-around back to Darius.
    await tester.tap(leftArrow);
    await tester.pump();
    expect(find.text('Darius'), findsOneWidget);
  });
}
