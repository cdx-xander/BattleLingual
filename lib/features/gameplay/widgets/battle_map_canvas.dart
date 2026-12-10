import 'dart:math';
import 'dart:ui' as ui;

import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/hero_direction.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:flutter/material.dart';

/// Distinguishes between hero energy power blasts and monster thrown paper attacks.
enum ProjectileKind { heroPower, monsterPaper }

/// Animated projectile travelling between hero and monster in world coordinates.
class CombatProjectile {
  final ProjectileKind kind;
  final Offset start;
  final Offset end;
  final double progress; // 0..1
  final Color primaryColor;
  final Color secondaryColor;
  final bool isBoss;

  const CombatProjectile({
    required this.kind,
    required this.start,
    required this.end,
    required this.progress,
    required this.primaryColor,
    required this.secondaryColor,
    this.isBoss = false,
  });
}

/// Expanding hit burst rendered when a projectile strikes its target.
class CombatImpactEffect {
  final ProjectileKind kind;
  final Offset center;
  final double progress; // 0..1
  final Color primaryColor;
  final Color secondaryColor;
  final bool isBoss;

  const CombatImpactEffect({
    required this.kind,
    required this.center,
    required this.progress,
    required this.primaryColor,
    required this.secondaryColor,
    this.isBoss = false,
  });
}

/// Floating combat text shown briefly over hero or monster on hit.
class FloatingDamageText {
  final String text;
  final Color color;
  final double worldX;
  final double worldY;
  final double progress; // 0..1
  final double fontSize;

  const FloatingDamageText({
    required this.text,
    required this.color,
    required this.worldX,
    required this.worldY,
    required this.progress,
    this.fontSize = 12.5,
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
  final String? speakingMonsterId;
  final List<CombatProjectile> projectiles;
  final List<CombatImpactEffect> impacts;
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
    this.speakingMonsterId,
    this.projectiles = const [],
    this.impacts = const [],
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
    _drawMonsters(canvas, camLeft, camTop, viewW, viewH);
    _drawHero(canvas, camLeft, camTop, viewW, viewH);
    _drawProjectiles(canvas);
    _drawImpacts(canvas);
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
    final goal = map.corridorCenter(map.config.endTile);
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

  /// Resolves the screen-space word+speaker badge bounds for hit-testing taps.
  static BattleMonster? findTappedSpeakerMonster({
    required Offset tapScreenPos,
    required Size viewportSize,
    required LoadedBattleMap map,
    required double cameraX,
    required double cameraY,
    required double zoom,
    required double heroX,
    required double heroY,
    required List<BattleMonster> monsters,
  }) {
    final viewW = viewportSize.width / zoom;
    final viewH = viewportSize.height / zoom;
    final maxCamX = max(0.0, map.worldWidth - viewW);
    final maxCamY = max(0.0, map.worldHeight - viewH);
    final camLeft = (cameraX - viewW / 2).clamp(0.0, maxCamX);
    final camTop = (cameraY - viewH / 2).clamp(0.0, maxCamY);
    final worldTap = Offset(
      camLeft + tapScreenPos.dx / zoom,
      camTop + tapScreenPos.dy / zoom,
    );

    const baseSize = 56.0;
    final safeTopY = camTop + (56.0 / zoom);
    final safeBottomY = camTop + viewH - (14.0 / zoom);
    final safeMinX = camLeft + 44.0;
    final safeMaxX = max(safeMinX, camLeft + viewW - 44.0);

    for (final monster in monsters) {
      if (!monster.isAlive) continue;
      final drawSize = monster.isBoss ? baseSize * 1.24 : baseSize;
      final layout = _computeMonsterOverlayLayout(
        monster: monster,
        drawSize: drawSize,
        heroX: heroX,
        heroY: heroY,
        safeTopY: safeTopY,
        safeBottomY: safeBottomY,
        safeMinX: safeMinX,
        safeMaxX: safeMaxX,
      );
      final badgeRect = _measureBadgeWorldRect(
        text: monster.currentWord.spanish,
        centerX: layout.badgeCenterX,
        bottomY: layout.badgeBottomY,
        fontSize: 11,
        showSpeaker: true,
      ).inflate(9.0);
      if (badgeRect.contains(worldTap)) {
        return monster;
      }
    }
    return null;
  }

  static ({
    double barCenterX,
    double barTopY,
    double badgeCenterX,
    double badgeBottomY,
  }) _computeMonsterOverlayLayout({
    required BattleMonster monster,
    required double drawSize,
    required double heroX,
    required double heroY,
    required double safeTopY,
    required double safeBottomY,
    required double safeMinX,
    required double safeMaxX,
  }) {
    final defaultBarTop = monster.worldY - (monster.isBoss ? 46 : 38);
    final defaultBadgeTop = defaultBarTop - 38;
    final heroNearX = (heroX - monster.worldX).abs() < 68;
    final heroAboveMonster =
        heroNearX && heroY < monster.worldY - 4 && (monster.worldY - heroY) < 96;
    final heroBelowMonster =
        heroNearX && heroY > monster.worldY + 4 && (heroY - monster.worldY) < 96;
    final clippedAtTop = defaultBadgeTop < safeTopY;
    final belowBarTop = monster.worldY + (drawSize * 0.5) + 14;
    final belowBadgeBottom = belowBarTop + 34;
    final fitsBelow = belowBadgeBottom <= safeBottomY;

    final labelCenterX = monster.worldX.clamp(safeMinX, safeMaxX);
    final placeBelow =
        (heroAboveMonster || clippedAtTop) && !heroBelowMonster && fitsBelow;

    if (placeBelow) {
      return (
        barCenterX: labelCenterX,
        barTopY: belowBarTop,
        badgeCenterX: labelCenterX,
        badgeBottomY: belowBadgeBottom,
      );
    }

    final adjustedBarTop =
        clippedAtTop ? max(defaultBarTop, safeTopY + 38) : defaultBarTop;
    final shiftedX = (heroAboveMonster && !fitsBelow)
        ? (heroX <= monster.worldX
            ? (monster.worldX + 28).clamp(safeMinX, safeMaxX)
            : (monster.worldX - 28).clamp(safeMinX, safeMaxX))
        : labelCenterX;
    return (
      barCenterX: shiftedX,
      barTopY: adjustedBarTop,
      badgeCenterX: shiftedX,
      badgeBottomY: adjustedBarTop - 16,
    );
  }

  static Rect _measureBadgeWorldRect({
    required String text,
    required double centerX,
    required double bottomY,
    required double fontSize,
    required bool showSpeaker,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    const padX = 7.0;
    const padY = 3.0;
    final speakerExtra = showSpeaker ? 16.0 : 0.0;
    final w = tp.width + padX * 2 + speakerExtra;
    final h = tp.height + padY * 2;
    return Rect.fromLTWH(centerX - w / 2, bottomY - h, w, h);
  }

  void _drawMonsters(
    Canvas canvas,
    double camLeft,
    double camTop,
    double viewW,
    double viewH,
  ) {
    final spritePaint = Paint()..filterQuality = FilterQuality.medium;
    const baseSize = 56.0;
    final safeTopY = camTop + (56.0 / zoom);
    final safeBottomY = camTop + viewH - (14.0 / zoom);
    final safeMinX = camLeft + 44.0;
    final safeMaxX = max(safeMinX, camLeft + viewW - 44.0);

    for (final monster in monsters) {
      final drawSize = monster.isBoss ? baseSize * 1.24 : baseSize;

      if (!monster.isAlive) {
        final defeatedSheet = monsterSheets[monster.defeatedSheetPath];
        if (defeatedSheet != null) {
          final cellW = defeatedSheet.width / 4;
          final cellH = defeatedSheet.height / 4;
          final frame = monster.defeatedFrame;
          final col = frame % 4;
          final row = frame ~/ 4;
          final srcRect = Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH);
          final dstRect = Rect.fromCenter(
            center: Offset(monster.worldX, monster.worldY + 4),
            width: drawSize,
            height: drawSize,
          );
          canvas.drawImageRect(defeatedSheet, srcRect, dstRect, spritePaint);
        }
        continue;
      }

      final isActive = activeMonster?.id == monster.id;
      if (isActive) {
        final ringPaint = Paint()
          ..color = AppColors.error.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0;
        canvas.drawCircle(
          Offset(monster.worldX, monster.worldY + 12),
          monster.isBoss ? 36 : 30,
          ringPaint,
        );
      }

      final sheet = monsterSheets[monster.standSheetPath];
      if (sheet != null) {
        final cellW = sheet.width / 4;
        final cellH = sheet.height / 4;
        final frame = monsterFrame % 16;
        final col = frame % 4;
        final row = frame ~/ 4;
        final srcRect = Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH);
        final dstRect = Rect.fromCenter(
          center: Offset(monster.worldX, monster.worldY),
          width: drawSize,
          height: drawSize,
        );
        canvas.drawImageRect(sheet, srcRect, dstRect, spritePaint);
      }

      // Auto-adjust overhead HP bar & Spanish word + speaker badge so they are
      // never clipped at the top of the screen or overlapped by the hero sprite.
      final layout = _computeMonsterOverlayLayout(
        monster: monster,
        drawSize: drawSize,
        heroX: heroX,
        heroY: heroY,
        safeTopY: safeTopY,
        safeBottomY: safeBottomY,
        safeMinX: safeMinX,
        safeMaxX: safeMaxX,
      );
      final isSpeaking = speakingMonsterId == monster.id;

      _drawMlHealthBar(
        canvas,
        centerX: layout.barCenterX,
        topY: layout.barTopY,
        width: monster.isBoss ? 72 : 58,
        currentHp: monster.currentHp,
        maxHp: monster.maxHp,
        fillColor: AppColors.error,
        label: monster.isBoss ? 'BOSS' : monster.name,
      );
      _drawBadge(
        canvas,
        text: monster.currentWord.spanish,
        centerX: layout.badgeCenterX,
        bottomY: layout.badgeBottomY,
        bgColor: isActive ? AppColors.accentGold : AppColors.backgroundDark,
        textColor: isActive ? AppColors.textOnParchment : AppColors.textPrimary,
        borderColor: isActive ? AppColors.buttonGoldLight : AppColors.accentGold,
        fontSize: 11,
        showSpeaker: true,
        isSpeaking: isSpeaking,
      );
    }
  }

  void _drawHero(
    Canvas canvas,
    double camLeft,
    double camTop,
    double viewW,
    double viewH,
  ) {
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

    // Flip hero HP bar below hero when close below a monster or near top HUD.
    final safeTopY = camTop + (56.0 / zoom);
    final safeBottomY = camTop + viewH - (14.0 / zoom);
    final blockedAboveByMonster = monsters.any(
      (m) =>
          m.isAlive &&
          (heroX - m.worldX).abs() < 64 &&
          heroY > m.worldY + 4 &&
          (heroY - m.worldY) < 88,
    );
    final defaultBarTop = heroY - 40;
    final belowBarTop = heroY + 36;
    final useBelow = (blockedAboveByMonster || defaultBarTop - 14 < safeTopY) &&
        belowBarTop + 10 <= safeBottomY;

    _drawMlHealthBar(
      canvas,
      centerX: heroX,
      topY: useBelow ? belowBarTop : max(defaultBarTop, safeTopY + 12),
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
    bool showSpeaker = false,
    bool isSpeaking = false,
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

    const padX = 7.0;
    const padY = 3.0;
    final speakerExtra = showSpeaker ? 16.0 : 0.0;
    final w = tp.width + padX * 2 + speakerExtra;
    final h = tp.height + padY * 2;
    final left = centerX - w / 2;
    final top = bottomY - h;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, w, h),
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
    tp.paint(canvas, Offset(left + padX, top + padY));

    if (showSpeaker) {
      final iconColor =
          isSpeaking ? AppColors.highlightCyan : borderColor;
      final sx = left + padX + tp.width + 5.0;
      final sy = top + h / 2;

      final cone = Path()
        ..moveTo(sx, sy - 2.2)
        ..lineTo(sx + 2.4, sy - 2.2)
        ..lineTo(sx + 5.0, sy - 4.4)
        ..lineTo(sx + 5.0, sy + 4.4)
        ..lineTo(sx + 2.4, sy + 2.2)
        ..lineTo(sx, sy + 2.2)
        ..close();
      canvas.drawPath(cone, Paint()..color = iconColor);

      final wavePaint = Paint()
        ..color = iconColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(sx + 5.5, sy), radius: 2.8),
        -0.75,
        1.5,
        false,
        wavePaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(sx + 5.5, sy), radius: 5.0),
        -0.75,
        1.5,
        false,
        wavePaint,
      );
    }
  }

  void _drawProjectiles(Canvas canvas) {
    for (final proj in projectiles) {
      final t = Curves.easeOutCubic.transform(proj.progress.clamp(0.0, 1.0));
      if (proj.kind == ProjectileKind.heroPower) {
        _drawHeroPowerProjectile(canvas, proj, t);
      } else {
        _drawMonsterPaperProjectile(canvas, proj, t);
      }
    }
  }

  void _drawHeroPowerProjectile(
    Canvas canvas,
    CombatProjectile proj,
    double t,
  ) {
    final pos = Offset.lerp(proj.start, proj.end, t)!;
    final delta = proj.end - proj.start;
    final dist = delta.distance;
    final dir = dist > 0.001 ? delta / dist : const Offset(1, 0);
    final perp = Offset(-dir.dy, dir.dx);
    final tailStart = Offset.lerp(proj.start, pos, 0.35)!;

    // Outer luminous aura trail
    canvas.drawLine(
      tailStart,
      pos,
      Paint()
        ..color = proj.secondaryColor.withValues(alpha: 0.35)
        ..strokeWidth = 11.0
        ..strokeCap = StrokeCap.round,
    );
    // Inner bright energy beam
    canvas.drawLine(
      Offset.lerp(tailStart, pos, 0.25)!,
      pos,
      Paint()
        ..color = proj.primaryColor.withValues(alpha: 0.78)
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );
    // Core white streak
    canvas.drawLine(
      Offset.lerp(tailStart, pos, 0.55)!,
      pos,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Trailing energy motes
    for (int i = 1; i <= 6; i++) {
      final backFrac = i * 0.09;
      final sampleT = (t - backFrac).clamp(0.0, 1.0);
      final samplePos = Offset.lerp(proj.start, proj.end, sampleT)! +
          perp * (sin((t * 14) + i * 1.4) * (2.5 + i * 0.45));
      final alpha = ((1.0 - i / 7.0) * 0.85).clamp(0.0, 1.0);
      canvas.drawCircle(
        samplePos,
        max(1.2, 3.6 - i * 0.4),
        Paint()..color = proj.primaryColor.withValues(alpha: alpha),
      );
    }

    // Soft outer halo
    canvas.drawCircle(
      pos,
      14.0,
      Paint()..color = proj.secondaryColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      pos,
      9.5,
      Paint()..color = proj.primaryColor.withValues(alpha: 0.58),
    );

    // Rotating 4-point star flare
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(t * pi * 3.5);
    final flarePath = Path();
    const outerR = 12.0;
    const innerR = 3.2;
    for (int i = 0; i < 8; i++) {
      final angle = i * (pi / 4);
      final r = i.isEven ? outerR : innerR;
      final px = cos(angle) * r;
      final py = sin(angle) * r;
      if (i == 0) {
        flarePath.moveTo(px, py);
      } else {
        flarePath.lineTo(px, py);
      }
    }
    flarePath.close();
    canvas.drawPath(
      flarePath,
      Paint()..color = proj.primaryColor.withValues(alpha: 0.95),
    );
    canvas.restore();

    // Hot white core
    canvas.drawCircle(
      pos,
      4.5,
      Paint()..color = Colors.white,
    );
  }

  void _drawMonsterPaperProjectile(
    Canvas canvas,
    CombatProjectile proj,
    double t,
  ) {
    final basePos = Offset.lerp(proj.start, proj.end, t)!;
    final arcY = -sin(t * pi) * 14.0;
    final pos = Offset(basePos.dx, basePos.dy + arcY);
    final auraColor =
        proj.isBoss ? const Color(0xFFAB47BC) : const Color(0xFFE53935);

    // Cursed trail behind thrown page
    for (int i = 1; i <= 4; i++) {
      final sampleT = (t - i * 0.06).clamp(0.0, 1.0);
      final sBase = Offset.lerp(proj.start, proj.end, sampleT)!;
      final sArc = -sin(sampleT * pi) * 14.0;
      canvas.drawCircle(
        Offset(sBase.dx, sBase.dy + sArc),
        max(1.5, 5.0 - i * 0.8),
        Paint()..color = auraColor.withValues(alpha: 0.32 - i * 0.06),
      );
    }

    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(t * pi * 4.8);

    // Subtle dark aura glow around paper
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-9, -7, 18, 14),
        const Radius.circular(3),
      ),
      Paint()..color = auraColor.withValues(alpha: 0.38),
    );

    // Parchment paper sheet
    const paperRect = Rect.fromLTWH(-7.5, -5.5, 15, 11);
    canvas.drawRect(
      paperRect.shift(const Offset(1, 1.2)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawRect(
      paperRect,
      Paint()..color = const Color(0xFFF6E7C8),
    );
    canvas.drawRect(
      paperRect,
      Paint()
        ..color = const Color(0xFF6D4C41)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Dark ink lines on the thrown paper
    final inkPaint = Paint()
      ..color = const Color(0xFF4E342E).withValues(alpha: 0.78)
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(-4.5, -2.5), const Offset(4.5, -2.5), inkPaint);
    canvas.drawLine(const Offset(-4.5, 0.0), const Offset(3.5, 0.0), inkPaint);
    canvas.drawLine(const Offset(-4.5, 2.5), const Offset(4.0, 2.5), inkPaint);

    canvas.restore();
  }

  void _drawImpacts(Canvas canvas) {
    for (final impact in impacts) {
      final p = impact.progress.clamp(0.0, 1.0);
      final fade = (1.0 - p).clamp(0.0, 1.0);
      if (impact.kind == ProjectileKind.heroPower) {
        // Outer shockwave ring
        canvas.drawCircle(
          impact.center,
          6.0 + p * 30.0,
          Paint()
            ..color = impact.primaryColor.withValues(alpha: fade * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2 * fade + 0.5,
        );
        // Inner secondary shockwave
        canvas.drawCircle(
          impact.center,
          4.0 + p * 18.0,
          Paint()
            ..color = impact.secondaryColor.withValues(alpha: fade * 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0 * fade + 0.4,
        );
        // Flash core
        if (p < 0.45) {
          final flashAlpha = (1.0 - p / 0.45) * 0.85;
          canvas.drawCircle(
            impact.center,
            13.0 * (1.0 - p),
            Paint()..color = Colors.white.withValues(alpha: flashAlpha),
          );
        }
        // Radial sparks
        for (int i = 0; i < 10; i++) {
          final angle = (i / 10.0) * 2 * pi + 0.3;
          final r = 5.0 + p * 28.0;
          final sparkPos = Offset(
            impact.center.dx + cos(angle) * r,
            impact.center.dy + sin(angle) * r,
          );
          canvas.drawCircle(
            sparkPos,
            max(1.0, 2.8 * fade),
            Paint()..color = impact.primaryColor.withValues(alpha: fade),
          );
        }
      } else {
        // Monster paper hit scatter on hero
        final hitColor =
            impact.isBoss ? const Color(0xFFAB47BC) : const Color(0xFFFF5252);
        canvas.drawCircle(
          impact.center,
          5.0 + p * 20.0,
          Paint()
            ..color = hitColor.withValues(alpha: fade * 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4 * fade + 0.4,
        );
        for (int i = 0; i < 6; i++) {
          final angle = (i / 6.0) * 2 * pi + p * 1.4;
          final r = 4.0 + p * 20.0;
          final scrapPos = Offset(
            impact.center.dx + cos(angle) * r,
            impact.center.dy + sin(angle) * r,
          );
          canvas.save();
          canvas.translate(scrapPos.dx, scrapPos.dy);
          canvas.rotate(angle + p * 4.0);
          canvas.drawRect(
            const Rect.fromLTWH(-2.5, -1.8, 5, 3.6),
            Paint()
              ..color = const Color(0xFFF6E7C8).withValues(alpha: fade * 0.95),
          );
          canvas.restore();
        }
      }
    }
  }

  void _drawFloatingTexts(Canvas canvas) {
    for (final ft in floatingTexts) {
      final opacity = (1.0 - ft.progress).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: ft.color.withValues(alpha: opacity),
            fontSize: ft.fontSize,
            fontWeight: FontWeight.w800,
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
      final yOffset = ft.progress * 24;
      tp.paint(canvas, Offset(ft.worldX - tp.width / 2, ft.worldY - yOffset));
    }
  }

  @override
  bool shouldRepaint(covariant BattleMapPainter oldDelegate) => true;
}
