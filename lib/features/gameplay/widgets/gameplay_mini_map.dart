import 'dart:math';

import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:flutter/material.dart';

/// Compact top-left medieval scout mini-map showing the real TMX terrain,
/// road trail, checkpoint & finish flag icons, active monsters, and live Hero location.
class GameplayMiniMap extends StatelessWidget {
  final LoadedBattleMap map;
  final List<BattleMonster> monsters;
  final List<BattleCheckpoint> checkpoints;
  final double heroX;
  final double heroY;
  final bool allMonstersDefeated;

  const GameplayMiniMap({
    super.key,
    required this.map,
    required this.monsters,
    this.checkpoints = const [],
    required this.heroX,
    required this.heroY,
    required this.allMonstersDefeated,
  });

  @override
  Widget build(BuildContext context) {
    final boxW = ResponsiveUtils.width(context, 136);
    final boxH = ResponsiveUtils.height(context, 78);

    return AppPaintedPanel(
      key: const ValueKey('gameplay_minimap'),
      width: boxW,
      height: boxH,
      cornerLength: ResponsiveUtils.scale(context, 9),
      borderWidth: 1.8,
      shadowBlur: 8,
      shadowOffset: const Offset(0, 3),
      padding: EdgeInsets.all(ResponsiveUtils.scale(context, 4)),
      clipChild: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _MiniMapPainter(
              map: map,
              monsters: monsters,
              checkpoints: checkpoints,
              heroX: heroX,
              heroY: heroY,
              allMonstersDefeated: allMonstersDefeated,
            ),
          ),
          Positioned(
            top: 2,
            right: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.backgroundDark.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'MAP',
                style: TextStyle(
                  color: AppColors.accentGold,
                  fontSize: 7.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  final LoadedBattleMap map;
  final List<BattleMonster> monsters;
  final List<BattleCheckpoint> checkpoints;
  final double heroX;
  final double heroY;
  final bool allMonstersDefeated;

  const _MiniMapPainter({
    required this.map,
    required this.monsters,
    required this.checkpoints,
    required this.heroX,
    required this.heroY,
    required this.allMonstersDefeated,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || map.worldWidth <= 0 || map.worldHeight <= 0) return;

    final scaleX = size.width / map.worldWidth;
    final scaleY = size.height / map.worldHeight;
    final scale = min(scaleX, scaleY);
    final offsetX = (size.width - map.worldWidth * scale) / 2;
    final offsetY = (size.height - map.worldHeight * scale) / 2;

    Offset toMini(double wx, double wy) =>
        Offset(offsetX + wx * scale, offsetY + wy * scale);

    final destRect = Rect.fromLTWH(
      offsetX,
      offsetY,
      map.worldWidth * scale,
      map.worldHeight * scale,
    );

    // Real TMX terrain & objects thumbnail (with dark slate fallback)
    final miniImg = map.miniMapImage;
    if (miniImg != null) {
      canvas.drawImageRect(
        miniImg,
        Rect.fromLTWH(0, 0, miniImg.width.toDouble(), miniImg.height.toDouble()),
        destRect,
        Paint()..filterQuality = FilterQuality.low,
      );
      canvas.drawRect(
        destRect,
        Paint()..color = AppColors.backgroundDark.withValues(alpha: 0.14),
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(destRect, const Radius.circular(4)),
        Paint()..color = AppColors.backgroundDark.withValues(alpha: 0.72),
      );
    }

    // Subtle highlighted road trail polyline so path stays unmistakable over snow/sand
    final path = map.orderedPath;
    if (path.length >= 2) {
      final pathShape = Path();
      final first = map.corridorCenter(path.first);
      final firstPt = toMini(first.dx, first.dy);
      pathShape.moveTo(firstPt.dx, firstPt.dy);
      for (int i = 1; i < path.length; i++) {
        final c = map.corridorCenter(path[i]);
        final p = toMini(c.dx, c.dy);
        pathShape.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        pathShape,
        Paint()
          ..color = AppColors.accentGold.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = max(2.2, map.tileWidth * scale * 0.65),
      );
    }

    // Checkpoint flag logos (medieval banner icons)
    for (final flag in checkpoints) {
      final fp = toMini(flag.worldX, flag.worldY);
      _drawFlagIcon(
        canvas,
        fp,
        pennantColor: flag.reached ? AppColors.accentGold : AppColors.accentAmber,
        poleHeight: 8.5,
      );
    }

    // Finish flag logo at the end goal
    final goal = map.corridorCenter(map.config.endTile);
    final goalPt = toMini(goal.dx, goal.dy);
    _drawFlagIcon(
      canvas,
      goalPt,
      pennantColor:
          allMonstersDefeated ? AppColors.accentGold : AppColors.highlightCyan,
      poleHeight: 10.5,
    );

    // Active monster markers
    for (final m in monsters) {
      if (!m.isAlive) continue;
      final mp = toMini(m.worldX, m.worldY);
      canvas.drawCircle(
        mp,
        m.isBoss ? 3.5 : 2.3,
        Paint()
          ..color = m.isBoss ? AppColors.highlightMagenta : AppColors.error,
      );
    }

    // Live Hero location beacon
    final heroPt = toMini(heroX, heroY);
    canvas.drawCircle(
      heroPt,
      6.5,
      Paint()..color = AppColors.highlightCyan.withValues(alpha: 0.36),
    );
    canvas.drawCircle(
      heroPt,
      4.5,
      Paint()
        ..color = AppColors.backgroundDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      heroPt,
      3.3,
      Paint()..color = AppColors.highlightCyan,
    );
    canvas.drawCircle(
      heroPt,
      1.4,
      Paint()..color = AppColors.surfaceParchment,
    );
  }

  void _drawFlagIcon(
    Canvas canvas,
    Offset basePos, {
    required Color pennantColor,
    required double poleHeight,
  }) {
    final top = Offset(basePos.dx, basePos.dy - poleHeight);
    canvas.drawCircle(
      basePos,
      2.0,
      Paint()..color = AppColors.backgroundDark.withValues(alpha: 0.85),
    );
    canvas.drawLine(
      basePos,
      top,
      Paint()
        ..color = AppColors.surfaceParchment
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    final flagShape = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(top.dx + poleHeight * 0.72, top.dy + poleHeight * 0.28)
      ..lineTo(top.dx, top.dy + poleHeight * 0.56)
      ..close();
    canvas.drawPath(flagShape, Paint()..color = pennantColor);
    canvas.drawCircle(
      top,
      1.3,
      Paint()..color = AppColors.accentGold,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniMapPainter oldDelegate) {
    return heroX != oldDelegate.heroX ||
        heroY != oldDelegate.heroY ||
        allMonstersDefeated != oldDelegate.allMonstersDefeated ||
        monsters != oldDelegate.monsters ||
        checkpoints != oldDelegate.checkpoints ||
        map != oldDelegate.map;
  }
}
