import 'dart:math';

import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:flutter/material.dart';

/// Auto-adjusted world position for a monster's HP bar and Spanish word badge.
typedef MonsterOverlayLayout = ({
  double barCenterX,
  double barTopY,
  double badgeCenterX,
  double badgeBottomY,
});

/// Shared Canvas helpers for overhead hero/monster HP bars, `[word 🔊]` badges,
/// viewport visibility gating, and tap hit-testing on the speaker icon inside Flame.
class BattleHudPainter {
  BattleHudPainter._();

  /// Returns true only when the entity itself is genuinely inside the visible camera screen.
  static bool isWorldPointVisibleInViewport(
    Rect visible,
    double worldX,
    double worldY, {
    double edgeInset = 18.0,
  }) {
    final insetX = min(edgeInset, visible.width / 3);
    final insetY = min(edgeInset, visible.height / 3);
    return worldX >= visible.left + insetX &&
        worldX <= visible.right - insetX &&
        worldY >= visible.top + insetY &&
        worldY <= visible.bottom - insetY;
  }

  static MonsterOverlayLayout computeMonsterOverlayLayout({
    required BattleMonster monster,
    required double drawSize,
    required double heroX,
    required double heroY,
    required double safeTopY,
    required double safeBottomY,
    required double safeMinX,
    required double safeMaxX,
  }) {
    final halfSize = drawSize * 0.5;
    final defaultBarTop =
        monster.worldY - halfSize - (monster.isBoss ? 20.0 : 16.0);
    final defaultBadgeTop = defaultBarTop - 38.0;
    final heroNearX = (heroX - monster.worldX).abs() < 68.0;
    final heroAboveMonster = heroNearX &&
        heroY < monster.worldY - 4.0 &&
        (monster.worldY - heroY) < 96.0;
    final heroBelowMonster = heroNearX &&
        heroY > monster.worldY + 4.0 &&
        (heroY - monster.worldY) < 96.0;
    final clippedAtTop = defaultBadgeTop < safeTopY;

    final belowBarTop = monster.worldY + halfSize + 18.0;
    final belowBadgeBottom = belowBarTop + 34.0;
    final fitsBelow = belowBadgeBottom <= safeBottomY;

    final labelCenterX = monster.worldX.clamp(safeMinX, safeMaxX);

    // 1. Default: cleanly above the monster whenever top space is free and hero isn't blocking above.
    if (!clippedAtTop && !heroAboveMonster) {
      return (
        barCenterX: labelCenterX,
        barTopY: defaultBarTop,
        badgeCenterX: labelCenterX,
        badgeBottomY: defaultBarTop - 16.0,
      );
    }

    // 2. Flip cleanly below the monster when hero is above or top HUD clips, if hero isn't underneath.
    if (!heroBelowMonster && fitsBelow) {
      return (
        barCenterX: labelCenterX,
        barTopY: belowBarTop,
        badgeCenterX: labelCenterX,
        badgeBottomY: belowBadgeBottom,
      );
    }

    // 3. When both above (top edge / hero) and below (hero underneath / bottom edge)
    //    are blocked, place the badge & HP bar to the clear side of the monster so
    //    the label never overlaps the monster sprite itself.
    final barHalfW = (monster.isBoss ? 72.0 : 58.0) * 0.5;
    final badgeRect = measureBadgeWorldRect(
      text: monster.worldBadgeLabel,
      centerX: 0,
      bottomY: 0,
      fontSize: 11,
      showSpeaker: monster.showSpeakerButton,
    );
    final overlayHalfW = max(barHalfW, badgeRect.width * 0.5);
    final sideOffset = halfSize + 10.0 + overlayHalfW;

    final rightCenter = (monster.worldX + sideOffset).clamp(safeMinX, safeMaxX);
    final leftCenter = (monster.worldX - sideOffset).clamp(safeMinX, safeMaxX);
    final rightClear = (rightCenter - monster.worldX).abs();
    final leftClear = (leftCenter - monster.worldX).abs();
    final minDesiredClear = halfSize + barHalfW;

    final double sideX;
    if (heroX < monster.worldX - 6.0 && rightClear >= minDesiredClear) {
      sideX = rightCenter;
    } else if (heroX > monster.worldX + 6.0 && leftClear >= minDesiredClear) {
      sideX = leftCenter;
    } else {
      sideX = rightClear >= leftClear ? rightCenter : leftCenter;
    }

    final minSideBarTop = safeTopY + 38.0;
    final maxSideBarTop = max(minSideBarTop, safeBottomY - 10.0);
    final sideBarTop =
        max(monster.worldY - 2.0, minSideBarTop).clamp(minSideBarTop, maxSideBarTop);

    return (
      barCenterX: sideX,
      barTopY: sideBarTop,
      badgeCenterX: sideX,
      badgeBottomY: sideBarTop - 16.0,
    );
  }

  static Rect measureBadgeWorldRect({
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

  static void drawHealthBar(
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

    final bgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, topY, width, barHeight),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(bgRect, Paint()..color = const Color(0xDD0B111E));

    final ratio = maxHp > 0 ? (currentHp / maxHp).clamp(0.0, 1.0) : 0.0;
    if (ratio > 0) {
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 1, topY + 1, (width - 2) * ratio, barHeight - 2),
        const Radius.circular(2.5),
      );
      canvas.drawRRect(fillRect, Paint()..color = fillColor);
    }

    canvas.drawRRect(
      bgRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }

  static void drawBadge(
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
      const Radius.circular(8),
    );

    canvas.drawRRect(
      rect.shift(const Offset(0, 1.5)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawRRect(rect, Paint()..color = bgColor.withValues(alpha: 0.95));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = borderColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    tp.paint(canvas, Offset(left + padX, top + padY));

    if (showSpeaker) {
      final iconColor = isSpeaking ? AppColors.highlightCyan : borderColor;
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
        Rect.fromCircle(center: Offset(sx + 5.2, sy), radius: 2.6),
        -0.75,
        1.5,
        false,
        wavePaint,
      );
      if (isSpeaking) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset(sx + 5.2, sy), radius: 4.6),
          -0.75,
          1.5,
          false,
          wavePaint,
        );
      }
    }
  }
}
