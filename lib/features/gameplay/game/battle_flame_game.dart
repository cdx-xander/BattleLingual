import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/features/gameplay/controller/gameplay_controller.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';

import 'battle_hud_painter.dart';
import 'battle_world_components.dart';
import 'combat_effect_components.dart';

/// Flame engine game hosting the 2D battle world, camera tracking,
/// directional hero sprites, monsters, combat projectiles, and speaker tap detection.
class BattleFlameGame extends FlameGame {
  static const double mapZoom = 1.18;

  final GameplayController controller;

  ui.Image? _heroWalkImage;
  ui.Image? _heroRestImage;
  ui.Image? _heroAttackImage;
  final Map<String, ui.Image> _monsterImages = {};

  HeroFlameComponent? _heroComponent;
  LoadedBattleMap? _builtForMap;
  bool _spritesReady = false;
  bool _isCameraDragging = false;
  double _panOffsetX = 0;
  double _panOffsetY = 0;

  String? _activeMovingMonsterId;
  double _monsterTurnRemaining = 0;
  double _monsterTurnPause = 0;
  int _monsterTurnCursor = 0;

  String? get activeMovingMonsterId => _activeMovingMonsterId;

  BattleFlameGame({required this.controller}) {
    controller.onCombatEffect = _spawnCombatEffect;
    controller.onHeroAttackAnim = () => _heroComponent?.triggerAttackAnimation();
    controller.onHeroRespawn = () => _heroComponent?.resetIdle();
    controller.onBattleReset = _rebuildWorldIfReady;
    controller.isMonsterVisibleOnScreen = isMonsterVisibleOnScreen;
    controller.addListener(_onControllerUpdated);
  }

  /// Returns true only when [monster] sits inside the active screen viewport.
  bool isMonsterVisibleOnScreen(BattleMonster monster) {
    if (size.x <= 0 || size.y <= 0) return false;
    return BattleHudPainter.isWorldPointVisibleInViewport(
      safeVisibleWorldRect,
      monster.worldX,
      monster.worldY,
      edgeInset: 18.0,
    );
  }

  @override
  Color backgroundColor() => const Color(0xFF0B111E);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.zoom = mapZoom;
    await _loadSpriteImages();
    _spritesReady = true;
    _rebuildWorldIfReady();
  }

  Future<void> _loadSpriteImages() async {
    final hero = controller.hero;
    final decoded = await Future.wait([
      _decodeImage(hero.walkSheetPath),
      _decodeImage(hero.restSheetPath),
      _decodeImage(hero.attackSheetPath),
      _decodeImage(AssetPaths.miniMonsterStandSheet),
      _decodeImage(AssetPaths.miniMonsterDefeatedSheet),
      _decodeImage(AssetPaths.bossMonsterStandSheet),
      _decodeImage(AssetPaths.bossMonsterDefeatedSheet),
    ]);

    _heroWalkImage = decoded[0];
    _heroRestImage = decoded[1];
    _heroAttackImage = decoded[2];
    _monsterImages[AssetPaths.miniMonsterStandSheet] = decoded[3];
    _monsterImages[AssetPaths.miniMonsterDefeatedSheet] = decoded[4];
    _monsterImages[AssetPaths.bossMonsterStandSheet] = decoded[5];
    _monsterImages[AssetPaths.bossMonsterDefeatedSheet] = decoded[6];
  }

  Future<ui.Image> _decodeImage(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  void _onControllerUpdated() {
    if (_spritesReady &&
        controller.map != null &&
        controller.map != _builtForMap) {
      _rebuildWorldIfReady();
    }
  }

  void _rebuildWorldIfReady() {
    final map = controller.map;
    if (!_spritesReady || map == null) return;
    _builtForMap = map;
    _activeMovingMonsterId = null;
    _monsterTurnRemaining = 0;
    _monsterTurnPause = 0;
    _monsterTurnCursor = 0;

    world.removeAll(world.children.toList());

    world.add(BattleMapComponent(map: map));

    for (int i = 0; i < controller.monsters.length; i++) {
      final m = controller.monsters[i];
      final stand = _monsterImages[m.standSheetPath]!;
      final defeated = _monsterImages[m.defeatedSheetPath]!;
      world.add(
        MonsterFlameComponent(
          monster: m,
          standImage: stand,
          defeatedImage: defeated,
          staggerIndex: i,
        ),
      );
    }

    final heroComp = HeroFlameComponent(
      walkImage: _heroWalkImage!,
      restImage: _heroRestImage!,
      attackImage: _heroAttackImage!,
    )..resetIdle();
    _heroComponent = heroComp;
    world.add(heroComp);

    _updateCameraCenter();
  }

  void startCameraPan() {
    if (controller.isOverlayOpen) return;
    _isCameraDragging = true;
  }

  void updateCameraPan(Offset screenDelta) {
    final map = controller.map;
    if (map == null || controller.isOverlayOpen) return;
    _isCameraDragging = true;

    final viewportW = size.x > 0 ? size.x : 874.0;
    final viewportH = size.y > 0 ? size.y : 402.0;
    final viewW = viewportW / mapZoom;
    final viewH = viewportH / mapZoom;

    final nextCenterX =
        controller.heroX + _panOffsetX - (screenDelta.dx / mapZoom);
    final nextCenterY =
        controller.heroY + _panOffsetY - (screenDelta.dy / mapZoom);

    final clampedCenterX = map.worldWidth <= viewW
        ? map.worldWidth / 2
        : nextCenterX.clamp(viewW / 2, map.worldWidth - viewW / 2);
    final clampedCenterY = map.worldHeight <= viewH
        ? map.worldHeight / 2
        : nextCenterY.clamp(viewH / 2, map.worldHeight - viewH / 2);

    _panOffsetX = clampedCenterX - controller.heroX;
    _panOffsetY = clampedCenterY - controller.heroY;
    _updateCameraCenter();
    controller.stopSpeakingIfOffscreen();
  }

  void endCameraPan() {
    _isCameraDragging = false;
  }

  Rect get safeVisibleWorldRect {
    final map = controller.map;
    final viewportW = size.x > 0 ? size.x : 874.0;
    final viewportH = size.y > 0 ? size.y : 402.0;
    final viewW = viewportW / mapZoom;
    final viewH = viewportH / mapZoom;
    final focusX = controller.heroX + _panOffsetX;
    final focusY = controller.heroY + _panOffsetY;

    if (map == null) {
      return Rect.fromCenter(
        center: Offset(focusX, focusY),
        width: viewW,
        height: viewH,
      );
    }

    final left = map.worldWidth <= viewW
        ? (map.worldWidth - viewW) / 2
        : (focusX - viewW / 2).clamp(0.0, map.worldWidth - viewW);
    final top = map.worldHeight <= viewH
        ? (map.worldHeight - viewH) / 2
        : (focusY - viewH / 2).clamp(0.0, map.worldHeight - viewH);
    return Rect.fromLTWH(left, top, viewW, viewH);
  }

  void _updateCameraCenter() {
    final visible = safeVisibleWorldRect;
    camera.viewfinder.position = Vector2(
      visible.left + visible.width / 2,
      visible.top + visible.height / 2,
    );
  }

  @override
  void update(double dt) {
    final clampedDt = dt.clamp(0.0, 0.05);
    _updateMonsterMovementTurn(clampedDt);
    super.update(clampedDt);
    if ((!_isCameraDragging || controller.activeMonster != null || controller.isOverlayOpen) &&
        (_panOffsetX != 0 || _panOffsetY != 0)) {
      if (controller.activeMonster != null || controller.isOverlayOpen) {
        _panOffsetX = 0;
        _panOffsetY = 0;
      } else {
        final decay = 1.0 - min(1.0, clampedDt * 14.0);
        _panOffsetX *= decay;
        _panOffsetY *= decay;
        if (_panOffsetX.abs() < 0.8) _panOffsetX = 0;
        if (_panOffsetY.abs() < 0.8) _panOffsetY = 0;
      }
    }
    _updateCameraCenter();
    controller.stopSpeakingIfOffscreen();
  }

  /// Ensures at most one visible monster performs active jump/movement at once.
  void _updateMonsterMovementTurn(double dt) {
    if (controller.isPaused || controller.isOverlayOpen) return;

    final visibleAlive = controller.monsters
        .where((m) => m.isAlive && isMonsterVisibleOnScreen(m))
        .toList();
    if (visibleAlive.isEmpty) {
      _activeMovingMonsterId = null;
      _monsterTurnRemaining = 0;
      return;
    }

    final engaged = controller.activeMonster;
    if (engaged != null && engaged.isAlive && isMonsterVisibleOnScreen(engaged)) {
      _activeMovingMonsterId = engaged.id;
      _monsterTurnRemaining = 0.96;
      return;
    }

    if (_activeMovingMonsterId != null) {
      final stillVisible = visibleAlive.any((m) => m.id == _activeMovingMonsterId);
      if (stillVisible && _monsterTurnRemaining > 0) {
        _monsterTurnRemaining -= dt;
        return;
      }
      _activeMovingMonsterId = null;
      _monsterTurnPause = 0.25;
      return;
    }

    if (_monsterTurnPause > 0) {
      _monsterTurnPause -= dt;
      return;
    }

    final picked = visibleAlive[_monsterTurnCursor % visibleAlive.length];
    _monsterTurnCursor = (_monsterTurnCursor + 1) % visibleAlive.length;
    _activeMovingMonsterId = picked.id;
    _monsterTurnRemaining = 0.96;
  }

  void _spawnCombatEffect({
    required double startX,
    required double startY,
    required double endX,
    required double endY,
    required Color primaryColor,
    required Color secondaryColor,
    required String floatingText,
    required Color textColor,
    required double textFontSize,
    required bool isHeroAttack,
    required bool isBoss,
  }) {
    world.add(
      CombatProjectileComponent(
        isHeroAttack: isHeroAttack,
        start: Offset(startX, startY),
        end: Offset(endX, endY),
        delay: isHeroAttack ? 0.06 : 0.02,
        duration: 0.26,
        primaryColor: primaryColor,
        secondaryColor: secondaryColor,
        isBoss: isBoss,
      ),
    );
    world.add(
      FloatingDamageComponent(
        text: floatingText,
        color: textColor,
        fontSize: textFontSize,
        worldX: endX,
        worldY: endY - 24,
      ),
    );
  }

  void handleTapAtScreen(Offset screenPos) {
    final map = controller.map;
    if (map == null || controller.isOverlayOpen) return;

    final visible = safeVisibleWorldRect;
    final worldTap = Offset(
      visible.left + screenPos.dx / mapZoom,
      visible.top + screenPos.dy / mapZoom,
    );
    final safeTopY = visible.top + (56.0 / mapZoom);
    final safeBottomY = visible.bottom - (14.0 / mapZoom);
    final safeMinX = visible.left + 44.0;
    final safeMaxX = max(safeMinX, visible.right - 44.0);

    for (final BattleMonster monster in controller.monsters) {
      if (!monster.isAlive || !monster.showSpeakerButton) continue;
      if (!BattleHudPainter.isWorldPointVisibleInViewport(
        visible,
        monster.worldX,
        monster.worldY,
        edgeInset: 18.0,
      )) {
        continue;
      }
      final drawSize = MonsterFlameComponent.drawSizeFor(monster);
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
      final badgeRect = BattleHudPainter.measureBadgeWorldRect(
        text: monster.worldBadgeLabel,
        centerX: layout.badgeCenterX,
        bottomY: layout.badgeBottomY,
        fontSize: 11,
        showSpeaker: monster.showSpeakerButton,
      ).inflate(9.0);
      if (badgeRect.contains(worldTap)) {
        unawaited(controller.speakMonsterWord(monster));
        return;
      }
    }
  }

  @override
  void onRemove() {
    controller.removeListener(_onControllerUpdated);
    super.onRemove();
  }
}
