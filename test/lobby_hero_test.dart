import 'package:battlelingual/core/constants/asset_paths.dart';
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

  testWidgets(
    'Lobby displays Aldric with the correct hero layout and three registered heroes',
    (WidgetTester tester) async {
      const screenSize = Size(874, 402);
      tester.view.physicalSize = screenSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: LobbyScreen()));

      // Precache single-frame PNG buttons so they have resolved dimensions for hit testing.
      await tester.runAsync(() async {
        final context = tester.element(find.byType(LobbyScreen));
        await precacheImage(const AssetImage(AssetPaths.arrowLeft), context);
        await precacheImage(const AssetImage(AssetPaths.arrowRight), context);
        await precacheImage(
          const AssetImage(AssetPaths.upgradeButton),
          context,
        );
        await precacheImage(const AssetImage(AssetPaths.backButton), context);
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify initial hero is Aldric with its standing GIF.
      expect(find.text('Aldric'), findsOneWidget);
      expect(find.text('Lv. 1'), findsOneWidget);
      expect(find.text('Health  850'), findsOneWidget);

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

      expect(defaultLobbyHeroes.map((hero) => hero.name).toList(), [
        'Aldric',
        'Ryo',
        'Raven',
      ]);
    },
  );
}
