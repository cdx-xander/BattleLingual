import 'dart:math';
import 'dart:ui' as ui;

import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/hero_direction.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:flutter/material.dart';

/// Floating combat text shown briefly over hero or monster on hit.
class FloatingDamageText {
  final String text;
  final Color color;
  final double worldX;
  final double worldY;
  final double progress; // 0..1

  const FloatingDamageText({
    required this.text,
    required this.color,
    required this.worldX,
    required this.worldY,
    required this.progress,
  });
}

/// Renders the sliced TMX ground layer, map objects, goal marker, monsters, hero,
/// and Mobile-Legends-style overhead HP bars & Spanish word tags.
class BattleMapPainter extends CustomPainter {
  final LoadedBattleMap map;
  final double cameraX;
  final double cameraY;
  final double zoom;

  final double heroX;
  final double heroY;
  final HeroDirection heroDirection;
  final int heroFrame;
  final ui.Image heroSheet;
  final String heroLabel;
  final double heroHp;
  final double heroMaxHp;

  final List<BattleMonster> monsters;
  final Map<String, ui.Image> monsterSheets;
  final int monsterFrame;
  final BattleMonster? activeMonster;
  final List<FloatingDamageText> floatingTexts;

  const BattleMapPainter({
    required this.map,
    required this.cameraX,
    required this.cameraY,
    required this.zoom,
    required this.heroX,
    required this.heroY,
    required this.heroDirection,
    required this.heroFrame,
    required this.heroSheet,
    required this.heroLabel,
    required this.heroHp,
    required this.heroMaxHp,
    required this.monsters,
    required this.monsterSheets,
    required this.monsterFrame,
    required this.activeMonster,
    required this.floatingTexts,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Clamp camera to map bounds while keeping hero centered when possible.
    final viewW = size.width / zoom;
    final viewH = size.height / zoom;
    final maxCamX = max(0.0, map.worldWidth - viewW);
    final maxCamY = max(0.0, map.worldHeight - viewH);
    final camLeft = (cameraX - viewW / 2).clamp(0.0, maxCamX);
    final camTop = (cameraY - viewH / 2).clamp(0.0, maxCamY);

    canvas.save();
    canvas.scale(zoom, zoom);
    canvas.translate(-camLeft, -camTop);

    _drawGroundTiles(canvas, camLeft, camTop, viewW, viewH);
    _drawGoalMarker(canvas);
    _drawMapObjects(canvas, camLeft, camTop, viewW, viewH);
    _drawMonsters(canvas);
    _drawHero(canvas);
    _drawFloatingTexts(canvas);

    canvas.restore();
  }

  void _drawGroundTiles(
    Canvas canvas,
    double camLeft,
    double camTop,
    double viewW,
    double viewH,
  ) {
    final startCol = max(0, (camLeft / map.tileWidth).floor());
    final endCol = min(map.width - 1, ((camLeft + viewW) / map.tileWidth).ceil());
    final startRow = max(0, (camTop / map.tileHeight).floor());
    final endRow =
        min(map.height - 1, ((camTop + viewH) / map.tileHeight).ceil());

    final tw = map.tileWidth.toDouble();
    final th = map.tileHeight.toDouble();
    final tilePaint = Paint()..filterQuality = FilterQuality.none;

    for (int ty = startRow; ty <= endRow; ty++) {
      final rowOffset = ty * map.width;
      for (int tx = startCol; tx <= endCol; tx++) {
        final gid = map.groundTiles[rowOffset + tx];
        if (gid < map.groundFirstGid) continue;
        final idx = gid - map.groundFirstGid;
        final sx = (idx % map.groundColumns) * tw;
        final sy = (idx ~/ map.groundColumns) * th;
        canvas.drawImageRect(
          map.groundSheet,
          Rect.fromLTWH(sx, sy, tw, th),
          Rect.fromLTWH(tx * tw, ty * th, tw, th),
          tilePaint,
        );
      }
    }
  }

  void _drawGoalMarker(Canvas canvas) {
    final goal = map.tileCenter(map.config.endTile);
    final allDefeated = monsters.every((m) => !m.isAlive);

    final glowPaint = Paint()
      ..color = (allDefeated ? AppColors.accentGold : AppColors.highlightCyan)
          .withValues(alpha: 0.45);
    canvas.drawCircle(goal, 26, glowPaint);

    final ringPaint = Paint()
      ..color = allDefeated ? AppColors.accentGold : AppColors.highlightCyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawCircle(goal, 22, ringPaint);

    _drawBadge(
      canvas,
      text: allDefeated ? 'FINISH!' : 'GOAL',
      centerX: goal.dx,
      bottomY: goal.dy - 26,
      bgColor: allDefeated ? AppColors.accentGold : AppColors.backgroundDark,
      textColor: allDefeated ? AppColors.textOnParchment : AppColors.textPrimary,
      borderColor: AppColors.accentGold,
      fontSize: 10,
    );
  }

  void _drawMapObjects(
    Canvas canvas,
    double camLeft,
    double camTop,
    double viewW,
    double viewH,
  ) {
    final objPaint = Paint()..filterQuality = FilterQuality.low;
    final viewRight = camLeft + viewW;
    final viewBottom = camTop + viewH;

    for (final obj in map.objects) {
      if (obj.x + obj.width < camLeft ||
          obj.x > viewRight ||
          obj.y + obj.height < camTop ||
          obj.y > viewBottom) {
        continue;
      }
      final img = map.objectImages[obj.imagePath];
      if (img == null) continue;
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromLTWH(obj.x, obj.y, obj.width, obj.height),
        objPaint,
      );
    }
  }

  void _drawMonsters(Canvas canvas) {
    final spritePaint = Paint()..filterQuality = FilterQuality.medium;
    const drawSize = 54.0;

    for (final monster in monsters) {
      if (!monster.isAlive) continue;

      final isActive = activeMonster?.id == monster.id;
      if (isActive) {
        final ringPaint = Paint()
          ..color = AppColors.error.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0;
        canvas.drawCircle(
          Offset(monster.worldX, monster.worldY + 12),
          28,
          ringPaint,
        );
      }

      final sheet = monsterSheets[monster.spriteSheetPath];
      if (sheet != null) {
        final cellW = sheet.width / 4;
        final cellH = sheet.height.toDouble();
        final col = monsterFrame % 4;
        final srcRect = Rect.fromLTWH(col * cellW, 0, cellW, cellH);
        final size = monster.isBoss ? drawSize * 1.18 : drawSize;
        final dstRect = Rect.fromCenter(
          center: Offset(monster.worldX, monster.worldY),
          width: size,
          height: size,
        );
        canvas.drawImageRect(sheet, srcRect, dstRect, spritePaint);
      }

      // ML-style HP bar above monster
      final barTop = monster.worldY - (monster.isBoss ? 44 : 38);
      _drawMlHealthBar(
        canvas,
        centerX: monster.worldX,
        topY: barTop,
        width: monster.isBoss ? 72 : 58,
        currentHp: monster.currentHp,
        maxHp: monster.maxHp,
        fillColor: AppColors.error,
        label: monster.isBoss ? 'BOSS' : monster.name,
      );

      // Spanish word badge above HP bar ("spanish word in their head")
      _drawBadge(
        canvas,
        text: monster.currentWord.spanish,
        centerX: monster.worldX,
        bottomY: barTop - 16,
        bgColor: isActive ? AppColors.accentGold : AppColors.backgroundDark,
        textColor:
            isActive ? AppColors.textOnParchment : AppColors.textPrimary,
        borderColor: isActive ? AppColors.buttonGoldLight : AppColors.accentGold,
        fontSize: 11,
      );
    }
  }

  void _drawHero(Canvas canvas) {
    final cellW = heroSheet.width / 4;
    final cellH = heroSheet.height / 4;
    final row = heroDirection.index;
    final col = heroFrame % 4;

    final srcRect = Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH);
    const drawSize = 54.0;
    final dstRect = Rect.fromCenter(
      center: Offset(heroX, heroY),
      width: drawSize,
      height: drawSize,
    );

    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.drawImageRect(heroSheet, srcRect, dstRect, paint);

    // ML-style HP bar above hero
    _drawMlHealthBar(
      canvas,
      centerX: heroX,
      topY: heroY - 40,
      width: 64,
      currentHp: heroHp,
      maxHp: heroMaxHp,
      fillColor: const Color(0xFF4CD964),
      label: heroLabel,
    );
  }

  void _drawMlHealthBar(
    Canvas canvas, {
    required double centerX,
    required double topY,
    required double width,
    required double currentHp,
    required double maxHp,
    required Color fillColor,
    required String label,
  }) {
    const barHeight = 7.0;
    final left = centerX - width / 2;

    // Name / Level text right above bar
    final tp = TextPainter(
      text: TextSpan(
        text: '$label  ${currentHp.ceil()}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(color: Colors.black, blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(centerX - tp.width / 2, topY - tp.height - 1));

    // Bar background
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, topY, width, barHeight),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      bgRect,
      Paint()..color = const Color(0xDD11111B),
    );

    // Fill
    final ratio = maxHp > 0 ? (currentHp / maxHp).clamp(0.0, 1.0) : 0.0;
    if (ratio > 0) {
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 1, topY + 1, (width - 2) * ratio, barHeight - 2),
        const Radius.circular(2),
      );
      canvas.drawRRect(fillRect, Paint()..color = fillColor);
    }

    // Mobile Legends style tick dividers (every 25%)
    final tickPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    for (int i = 1; i < 4; i++) {
      final tx = left + (width * i / 4);
      canvas.drawLine(
        Offset(tx, topY + 1),
        Offset(tx, topY + barHeight - 1),
        tickPaint,
      );
    }

    // Gold/dark outer border
    canvas.drawRRect(
      bgRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _drawBadge(
    Canvas canvas, {
    required String text,
    required double centerX,
    required double bottomY,
    required Color bgColor,
    required Color textColor,
    required Color borderColor,
    required double fontSize,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final padX = 7.0;
    final padY = 3.0;
    final w = tp.width + padX * 2;
    final h = tp.height + padY * 2;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(centerX - w / 2, bottomY - h, w, h),
      const Radius.circular(6),
    );

    canvas.drawRRect(
      rect.shift(const Offset(0, 1.5)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawRRect(rect, Paint()..color = bgColor.withValues(alpha: 0.94));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    tp.paint(canvas, Offset(centerX - tp.width / 2, bottomY - h + padY));
  }

  void _drawFloatingTexts(Canvas canvas) {
    for (final ft in floatingTexts) {
      final opacity = (1.0 - ft.progress).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: ft.color.withValues(alpha: opacity),
            fontSize: 13,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: opacity),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final yOffset = ft.progress * 26;
      tp.paint(canvas, Offset(ft.worldX - tp.width / 2, ft.worldY - yOffset));
    }
  }

  @override
  bool shouldRepaint(covariant BattleMapPainter oldDelegate) => true;
}
