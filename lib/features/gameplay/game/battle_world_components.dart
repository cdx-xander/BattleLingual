import 'dart:math';
import 'dart:ui' as ui;

import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/hero_direction.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:flame/components.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/material.dart';

import 'battle_flame_game.dart';
import 'battle_hud_painter.dart';

/// Flame component drawing visible `.tmx` ground tiles, finish ring, and Y-sorted map objects.
class BattleMapComponent extends Component
    with HasGameReference<BattleFlameGame> {
  final LoadedBattleMap map;

  BattleMapComponent({required this.map}) : super(priority: 0);

  @override
  void render(Canvas canvas) {
    final visible = game.safeVisibleWorldRect;
    final camLeft = visible.left;
    final camTop = visible.top;
    final viewW = visible.width;
    final viewH = visible.height;

    _drawGroundTiles(canvas, camLeft, camTop, viewW, viewH);
    _drawCheckpointFlags(canvas, visible);
    _drawGoalMarker(canvas, visible);
    _drawMapObjects(canvas, camLeft, camTop, viewW, viewH);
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
    final baseTileSet = map.groundTilesets.isNotEmpty ? map.groundTilesets.last : null;

    for (int ty = startRow; ty <= endRow; ty++) {
      final rowOffset = ty * map.width;
      for (int tx = startCol; tx <= endCol; tx++) {
        final gid = map.groundTiles[rowOffset + tx];
        if (gid <= 0) continue;

        final spriteOverlay = map.groundTileSprites[gid];
        if (spriteOverlay != null) {
          // Draw base ground tile underneath standalone overlay sprites.
          if (baseTileSet != null) {
            canvas.drawImageRect(
              baseTileSet.sheet,
              Rect.fromLTWH(0, 0, tw, th),
              Rect.fromLTWH(tx * tw, ty * th, tw, th),
              tilePaint,
            );
          }
          canvas.drawImageRect(
            spriteOverlay,
            Rect.fromLTWH(
              0,
              0,
              spriteOverlay.width.toDouble(),
              spriteOverlay.height.toDouble(),
            ),
            Rect.fromLTWH(tx * tw, ty * th, tw, th),
            tilePaint,
          );
          continue;
        }

        GroundTileset? matchedSheet;
        for (final ts in map.groundTilesets) {
          if (ts.containsGid(gid)) {
            matchedSheet = ts;
            break;
          }
        }
        if (matchedSheet == null) continue;

        final idx = gid - matchedSheet.firstGid;
        final sx = (idx % matchedSheet.columns) * tw;
        final sy = (idx ~/ matchedSheet.columns) * th;
        canvas.drawImageRect(
          matchedSheet.sheet,
          Rect.fromLTWH(sx, sy, tw, th),
          Rect.fromLTWH(tx * tw, ty * th, tw, th),
          tilePaint,
        );
      }
    }
  }

  void _drawGoalMarker(Canvas canvas, Rect visible) {
    final goal = map.corridorCenter(map.config.endTile);
    if (!BattleHudPainter.isWorldPointVisibleInViewport(
      visible,
      goal.dx,
      goal.dy,
      edgeInset: 0,
    )) {
      return;
    }
    final allDefeated = game.controller.allMonstersDefeated;

    canvas.drawCircle(
      goal,
      26,
      Paint()
        ..color = (allDefeated ? AppColors.accentGold : AppColors.highlightCyan)
            .withValues(alpha: 0.42),
    );
    canvas.drawCircle(
      goal,
      22,
      Paint()
        ..color = allDefeated ? AppColors.accentGold : AppColors.highlightCyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Grand finish banner pole beside the goal stone ring
    final poleBase = Offset(goal.dx + 14, goal.dy + 2);
    final poleTop = Offset(poleBase.dx, poleBase.dy - 30);
    canvas.drawLine(
      poleBase,
      poleTop,
      Paint()
        ..color = AppColors.surfaceParchment
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    final finishFlag = Path()
      ..moveTo(poleTop.dx, poleTop.dy)
      ..lineTo(poleTop.dx + 17, poleTop.dy + 6)
      ..lineTo(poleTop.dx, poleTop.dy + 13)
      ..close();
    canvas.drawPath(
      finishFlag,
      Paint()
        ..color =
            allDefeated ? AppColors.accentGold : AppColors.highlightCyan,
    );

    if (BattleHudPainter.isWorldPointVisibleInViewport(
      visible,
      goal.dx,
      goal.dy,
      edgeInset: 18,
    )) {
      BattleHudPainter.drawBadge(
        canvas,
        text: allDefeated ? 'FINISH FLAG!' : 'FINISH',
        centerX: goal.dx,
        bottomY: goal.dy - 26,
        bgColor: allDefeated ? AppColors.accentGold : AppColors.backgroundDark,
        textColor:
            allDefeated ? AppColors.textOnParchment : AppColors.textPrimary,
        borderColor: AppColors.accentGold,
        fontSize: 10,
      );
    }
  }

  void _drawCheckpointFlags(Canvas canvas, Rect visible) {
    final checkpoints = game.controller.checkpoints;
    if (checkpoints.isEmpty) return;

    for (final flag in checkpoints) {
      if (!BattleHudPainter.isWorldPointVisibleInViewport(
        visible,
        flag.worldX,
        flag.worldY,
        edgeInset: 0,
      )) {
        continue;
      }

      final pos = Offset(flag.worldX, flag.worldY);
      final reached = flag.reached;
      final ready = !reached &&
          game.controller.monsters
              .where((m) => m.pathIndex <= flag.pathIndex)
              .every((m) => !m.isAlive);

      final ringColor = reached
          ? AppColors.accentGold
          : ready
              ? AppColors.highlightCyan
              : AppColors.accentAmber;

      // Ground rune circle
      canvas.drawCircle(
        pos,
        18,
        Paint()..color = ringColor.withValues(alpha: reached ? 0.34 : 0.20),
      );
      canvas.drawCircle(
        pos,
        15,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );

      // Stone pedestal + flag pole + waving medieval pennant
      final base = Offset(flag.worldX, flag.worldY + 4);
      final top = Offset(flag.worldX, flag.worldY - 26);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base, width: 14, height: 6),
          const Radius.circular(2),
        ),
        Paint()..color = AppColors.textMuted,
      );
      canvas.drawLine(
        base,
        top,
        Paint()
          ..color = AppColors.surfaceParchment
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );

      final pennant = Path()
        ..moveTo(top.dx, top.dy + 1)
        ..lineTo(top.dx + 16, top.dy + 6)
        ..lineTo(top.dx, top.dy + 12)
        ..close();
      canvas.drawPath(
        pennant,
        Paint()
          ..color = reached
              ? AppColors.accentGold
              : ready
                  ? AppColors.highlightCyan
                  : AppColors.error,
      );
      canvas.drawCircle(
        top,
        2.6,
        Paint()..color = AppColors.accentGold,
      );

      if (BattleHudPainter.isWorldPointVisibleInViewport(
        visible,
        flag.worldX,
        flag.worldY,
        edgeInset: 18,
      )) {
        BattleHudPainter.drawBadge(
          canvas,
          text: reached
              ? 'RESPAWN ${flag.label.toUpperCase()}'
              : ready
                  ? '${flag.label.toUpperCase()} READY!'
                  : flag.label.toUpperCase(),
          centerX: flag.worldX,
          bottomY: flag.worldY - 28,
          bgColor: reached ? AppColors.accentGold : AppColors.backgroundDark,
          textColor:
              reached ? AppColors.textOnParchment : AppColors.textPrimary,
          borderColor: ringColor,
          fontSize: 9.5,
        );
      }
    }
  }

  void _drawMapObjects(
    Canvas canvas,
    double camLeft,
    double camTop,
    double viewW,
    double viewH,
  ) {
    final objPaint = Paint()..filterQuality = FilterQuality.none;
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
}

/// Flame component driving hero path movement, directional 4x4 SpriteSheet animations,
/// and auto-adjusting green HP bar.
class HeroFlameComponent extends Component
    with HasGameReference<BattleFlameGame> {
  static const double moveSpeedPxPerSec = 135.0;
  static const double drawSize = 44.0;

  final SpriteSheet walkSheet;
  final SpriteSheet restSheet;
  final SpriteSheet attackSheet;

  HeroDirection direction = HeroDirection.down;
  HeroAnimState animState = HeroAnimState.rest;
  int _frame = 0;
  double _walkTimer = 0;
  double _restTimer = 0;
  double _attackElapsed = 0;
  double _stepSoundTimer = 0;

  HeroFlameComponent({
    required ui.Image walkImage,
    required ui.Image restImage,
    required ui.Image attackImage,
  })  : walkSheet = SpriteSheet(
          image: walkImage,
          srcSize: Vector2(walkImage.width / 4, walkImage.height / 4),
        ),
        restSheet = SpriteSheet(
          image: restImage,
          srcSize: Vector2(restImage.width / 4, restImage.height / 4),
        ),
        attackSheet = SpriteSheet(
          image: attackImage,
          srcSize: Vector2(attackImage.width / 4, attackImage.height / 4),
        ),
        super(priority: 20);

  void triggerAttackAnimation() {
    animState = HeroAnimState.attack;
    _attackElapsed = 0;
    _frame = 0;
  }

  void resetIdle() {
    direction = HeroDirection.down;
    animState = HeroAnimState.rest;
    _frame = 0;
    _walkTimer = 0;
    _restTimer = 0;
    _attackElapsed = 0;
    _stepSoundTimer = 0;
  }

  @override
  void update(double dt) {
    final controller = game.controller;
    if (controller.isPaused || controller.isOverlayOpen) {
      return;
    }

    if (animState == HeroAnimState.attack) {
      _attackElapsed += dt;
      _frame = (_attackElapsed / 0.11).floor().clamp(0, 3);
      if (_attackElapsed >= 0.44) {
        animState = HeroAnimState.rest;
        _frame = 0;
        _restTimer = 0;
      }
      return;
    }

    final dir = controller.activeMonster == null
        ? controller.activeMoveDirection
        : null;
    if (dir != null) {
      direction = dir;
      if (animState != HeroAnimState.walk) {
        animState = HeroAnimState.walk;
        _frame = 0;
        _walkTimer = 0;
      }

      final step = moveSpeedPxPerSec * dt;
      double dx = 0;
      double dy = 0;
      switch (dir) {
        case HeroDirection.up:
          dy = -step;
        case HeroDirection.down:
          dy = step;
        case HeroDirection.left:
          dx = -step;
        case HeroDirection.right:
          dx = step;
      }

      final nextPos = controller.moveAlongPath(
        controller.heroX,
        controller.heroY,
        dx,
        dy,
      );
      final moved =
          nextPos.dx != controller.heroX || nextPos.dy != controller.heroY;
      controller.updateHeroWorldPos(nextPos.dx, nextPos.dy, moved: moved);

      _walkTimer += dt;
      if (_walkTimer >= 0.14) {
        _walkTimer = 0;
        _frame = (_frame + 1) % 4;
      }
      if (moved) {
        _stepSoundTimer -= dt;
        if (_stepSoundTimer <= 0) {
          _stepSoundTimer = 0.28;
          AudioService.instance.playHeroStep(controller.hero.id);
        }
      }
    } else {
      _stepSoundTimer = 0;
      if (animState != HeroAnimState.rest) {
        animState = HeroAnimState.rest;
        _frame = 0;
        _restTimer = 0;
        _walkTimer = 0;
      } else {
        _restTimer += dt;
        if (_restTimer >= 0.26) {
          _restTimer = 0;
          _frame = (_frame + 1) % 4;
        }
      }
    }
  }

  SpriteSheet get _activeSheet => switch (animState) {
        HeroAnimState.walk => walkSheet,
        HeroAnimState.attack => attackSheet,
        HeroAnimState.rest => restSheet,
      };

  @override
  void render(Canvas canvas) {
    final controller = game.controller;
    final hx = controller.heroX;
    final hy = controller.heroY;

    final sprite = _activeSheet.getSprite(direction.index, _frame % 4);
    sprite.render(
      canvas,
      position: Vector2(hx, hy),
      size: Vector2.all(drawSize),
      anchor: Anchor.center,
    );

    final visible = game.safeVisibleWorldRect;
    final zoom = BattleFlameGame.mapZoom;
    final safeTopY = visible.top + (56.0 / zoom);
    final safeBottomY = visible.bottom - (14.0 / zoom);

    final blockedAboveByMonster = controller.monsters.any(
      (m) =>
          m.isAlive &&
          (hx - m.worldX).abs() < 64 &&
          hy > m.worldY + 4 &&
          (hy - m.worldY) < 88,
    );
    final defaultBarTop = hy - 36;
    final belowBarTop = hy + 30;
    final useBelow = (blockedAboveByMonster || defaultBarTop - 14 < safeTopY) &&
        belowBarTop + 10 <= safeBottomY;

    BattleHudPainter.drawHealthBar(
      canvas,
      centerX: hx,
      topY: useBelow ? belowBarTop : max(defaultBarTop, safeTopY + 12),
      width: 64,
      currentHp: controller.heroHp,
      maxHp: controller.heroMaxHp,
      fillColor: const Color(0xFF4CD964),
      label: '${controller.hero.name} Lv.${controller.hero.level}',
    );
  }
}

/// Flame component for a vocabulary monster (standing/defeated 4x4 SpriteSheet +
/// overhead HP bar + clickable Spanish pronunciation badge).
class MonsterFlameComponent extends Component
    with HasGameReference<BattleFlameGame> {
  static const double baseSize = 44.0;
  static const double bossSize = 52.0;

  static double drawSizeFor(BattleMonster monster) =>
      monster.isBoss ? bossSize : baseSize;

  final BattleMonster monster;
  final SpriteSheet standSheet;
  final SpriteSheet defeatedSheet;
  final int staggerIndex;

  double _idleTimer = 0;
  int _idleFrame = 0;
  double _activeElapsed = 0;

  MonsterFlameComponent({
    required this.monster,
    required ui.Image standImage,
    required ui.Image defeatedImage,
    this.staggerIndex = 0,
  })  : _idleFrame = (staggerIndex * 2) % 8,
        standSheet = SpriteSheet(
          image: standImage,
          srcSize: Vector2(standImage.width / 4, standImage.height / 4),
        ),
        defeatedSheet = SpriteSheet(
          image: defeatedImage,
          srcSize: Vector2(defeatedImage.width / 4, defeatedImage.height / 4),
        ),
        super(priority: 15);

  /// True only for the single visible monster currently taking a movement turn.
  bool get isActivelyMoving =>
      monster.isAlive && game.activeMovingMonsterId == monster.id;

  @override
  void update(double dt) {
    final controller = game.controller;
    if (controller.isPaused || controller.isOverlayOpen) {
      return;
    }
    if (monster.isAlive) {
      if (isActivelyMoving) {
        _activeElapsed += dt;
      } else {
        _activeElapsed = 0;
        final idleInterval = 0.26 + (staggerIndex % 4) * 0.05;
        _idleTimer += dt;
        if (_idleTimer >= idleInterval) {
          _idleTimer = 0;
          // Rows 0..1 hold calm in-place standing frames so non-active monsters
          // never hop or move in lockstep at the same time.
          _idleFrame = (_idleFrame + 1) % 8;
        }
      }
    } else if (monster.defeatAnimElapsed < 1.25) {
      monster.defeatAnimElapsed += dt;
    }
  }

  @override
  void render(Canvas canvas) {
    final drawSize = drawSizeFor(monster);

    if (!monster.isAlive) {
      final f = monster.defeatedFrame;
      defeatedSheet.getSprite(f ~/ 4, f % 4).render(
            canvas,
            position: Vector2(monster.worldX, monster.worldY + 4),
            size: Vector2.all(drawSize),
            anchor: Anchor.center,
          );
      return;
    }

    final controller = game.controller;
    final isActive = controller.activeMonster?.id == monster.id;
    if (isActive) {
      canvas.drawCircle(
        Offset(monster.worldX, monster.worldY + 10),
        monster.isBoss ? 30 : 25,
        Paint()
          ..color = AppColors.error.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    }

    final f = isActivelyMoving
        ? 8 + ((_activeElapsed / 0.12).floor() % 8)
        : (_idleFrame % 8);
    standSheet.getSprite(f ~/ 4, f % 4).render(
          canvas,
          position: Vector2(monster.worldX, monster.worldY),
          size: Vector2.all(drawSize),
          anchor: Anchor.center,
        );

    final visible = game.safeVisibleWorldRect;
    // Only draw monster floating HP bar & word text when the monster is really visible on screen.
    if (!BattleHudPainter.isWorldPointVisibleInViewport(
      visible,
      monster.worldX,
      monster.worldY,
      edgeInset: 18.0,
    )) {
      return;
    }

    final zoom = BattleFlameGame.mapZoom;
    final safeTopY = visible.top + (56.0 / zoom);
    final safeBottomY = visible.bottom - (14.0 / zoom);
    final safeMinX = visible.left + 44.0;
    final safeMaxX = max(safeMinX, visible.right - 44.0);

    final layout = BattleHudPainter.computeMonsterOverlayLayout(
      monster: monster,
      drawSize: drawSize,
      heroX: controller.heroX,
      heroY: controller.heroY,
      safeTopY: safeTopY,
      safeBottomY: safeBottomY,
      safeMinX: safeMinX,
      safeMaxX: safeMaxX,
    );

    BattleHudPainter.drawHealthBar(
      canvas,
      centerX: layout.barCenterX,
      topY: layout.barTopY,
      width: monster.isBoss ? 72 : 58,
      currentHp: monster.currentHp,
      maxHp: monster.maxHp,
      fillColor: AppColors.error,
      label: monster.isBoss ? 'BOSS' : monster.name,
    );

    BattleHudPainter.drawBadge(
      canvas,
      text: monster.worldBadgeLabel,
      centerX: layout.badgeCenterX,
      bottomY: layout.badgeBottomY,
      bgColor: isActive ? AppColors.accentGold : AppColors.backgroundDark,
      textColor: isActive ? AppColors.textOnParchment : AppColors.textPrimary,
      borderColor: isActive ? AppColors.buttonGoldLight : AppColors.accentGold,
      fontSize: 11,
      showSpeaker: monster.showSpeakerButton,
      isSpeaking: controller.speakingMonsterId == monster.id,
    );
  }
}
