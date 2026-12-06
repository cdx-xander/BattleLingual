import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/hero_direction.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:battlelingual/features/gameplay/services/tiled_map_loader.dart';
import 'package:battlelingual/features/gameplay/widgets/battle_map_canvas.dart';
import 'package:battlelingual/features/gameplay/widgets/gameplay_controls.dart';
import 'package:battlelingual/features/gameplay/widgets/gameplay_end_overlay.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/screens/library_screen.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/settings/widgets/settings_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

class GameplayScreen extends StatefulWidget {
  final LobbyHero hero;
  final LibraryCategory topic;
  final BattleMapConfig? fixedMap;

  GameplayScreen({
    super.key,
    LobbyHero? hero,
    this.topic = LibraryCategory.greetings,
    this.fixedMap,
  }) : hero = hero ?? defaultLobbyHeroes.first;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with SingleTickerProviderStateMixin {
  static const double _moveSpeedPxPerSec = 135.0;
  static const double _monsterTriggerRadius = 64.0;
  static const double _goalTriggerRadius = 38.0;
  static const double _zoom = 1.65;

  final Random _random = Random();
  final FocusNode _focusNode = FocusNode();
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  LoadedBattleMap? _map;
  ui.Image? _heroSheet;
  Map<String, ui.Image> _monsterSheets = {};
  String? _loadError;

  // Hero runtime state
  double _heroX = 0;
  double _heroY = 0;
  HeroDirection _heroDirection = HeroDirection.down;
  double _walkAnimTimer = 0;
  int _heroFrame = 1;
  double _heroHp = 100;
  double _heroMaxHp = 100;

  // Controls state
  HeroDirection? _buttonDirection;
  bool _movedDuringHold = false;
  final Set<LogicalKeyboardKey> _heldKeys = {};

  // Monster & combat state
  List<BattleMonster> _monsters = [];
  BattleMonster? _activeMonster;
  double _monsterAnimTimer = 0;
  int _monsterFrame = 0;
  int? _selectedOptionIndex;
  bool? _lastAnswerCorrect;
  late List<LibraryWordItem> _topicWords;

  // Floating combat texts
  final List<_ActiveFloatingText> _floatingTexts = [];

  // Battle outcome
  bool _isPaused = false;
  bool _isVictory = false;
  bool _isDefeat = false;
  int _correctAnswers = 0;
  int _wrongAnswers = 0;
  int _coinsEarned = 0;
  int _gemsEarned = 0;
  int _expEarned = 0;

  @override
  void initState() {
    super.initState();
    _heroMaxHp = widget.hero.health;
    _heroHp = widget.hero.health;
    _topicWords = defaultSpanishLibraryWords
        .where((w) => w.category == widget.topic)
        .toList();
    if (_topicWords.isEmpty) {
      _topicWords = List<LibraryWordItem>.from(defaultSpanishLibraryWords);
    }

    _ticker = createTicker(_onTick);
    AudioService.instance.startGameplayAmbience();
    _initBattle();
  }

  Future<void> _initBattle() async {
    try {
      final chosenMap = widget.fixedMap ??
          battleMapConfigs[_random.nextInt(battleMapConfigs.length)];
      final heroSheetPath = widget.hero.walkSheetPath;

      final results = await Future.wait([
        TiledMapLoader.load(chosenMap),
        _decodeImage(heroSheetPath),
        _decodeImage(AssetPaths.monsterSlimeSheet),
        _decodeImage(AssetPaths.monsterGoblinSheet),
        _decodeImage(AssetPaths.monsterOrcSheet),
        _decodeImage(AssetPaths.monsterDragonSheet),
      ]);

      if (!mounted) return;
      final loadedMap = results[0] as LoadedBattleMap;
      final heroSheet = results[1] as ui.Image;
      final monsterSheets = <String, ui.Image>{
        AssetPaths.monsterSlimeSheet: results[2] as ui.Image,
        AssetPaths.monsterGoblinSheet: results[3] as ui.Image,
        AssetPaths.monsterOrcSheet: results[4] as ui.Image,
        AssetPaths.monsterDragonSheet: results[5] as ui.Image,
      };

      final startCenter = loadedMap.tileCenter(loadedMap.config.startTile);
      final monsters = _spawnMonstersAlongPath(loadedMap);

      setState(() {
        _map = loadedMap;
        _heroSheet = heroSheet;
        _monsterSheets = monsterSheets;
        _heroX = startCenter.dx;
        _heroY = startCenter.dy;
        _heroDirection = HeroDirection.down;
        _heroFrame = 1;
        _heroHp = _heroMaxHp;
        _monsters = monsters;
        _activeMonster = null;
        _selectedOptionIndex = null;
        _lastAnswerCorrect = null;
        _floatingTexts.clear();
        _isVictory = false;
        _isDefeat = false;
        _correctAnswers = 0;
        _wrongAnswers = 0;
        _coinsEarned = 0;
        _gemsEarned = 0;
        _expEarned = 0;
        _lastElapsed = Duration.zero;
      });

      if (!_ticker.isActive) {
        _ticker.start();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = e.toString());
      }
    }
  }

  Future<ui.Image> _decodeImage(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  List<BattleMonster> _spawnMonstersAlongPath(LoadedBattleMap map) {
    final path = map.orderedPath;
    if (path.length < 6) return [];

    const fractions = [0.18, 0.35, 0.52, 0.70, 0.88];
    const specs = [
      (name: 'Slime', sheet: AssetPaths.monsterSlimeSheet, hp: 300.0, boss: false),
      (name: 'Goblin', sheet: AssetPaths.monsterGoblinSheet, hp: 320.0, boss: false),
      (name: 'Orc', sheet: AssetPaths.monsterOrcSheet, hp: 360.0, boss: false),
      (name: 'Goblin', sheet: AssetPaths.monsterGoblinSheet, hp: 360.0, boss: false),
      (name: 'Shadow Drake', sheet: AssetPaths.monsterDragonSheet, hp: 480.0, boss: true),
    ];

    final shuffledWords = List<LibraryWordItem>.from(_topicWords)..shuffle(_random);
    final spawned = <BattleMonster>[];

    for (int i = 0; i < fractions.length; i++) {
      final idx = (path.length * fractions[i])
          .round()
          .clamp(2, path.length - 3);
      final tile = path[idx];
      final center = map.tileCenter(tile);
      final word = shuffledWords[i % shuffledWords.length];
      final spec = specs[i];

      spawned.add(
        BattleMonster(
          id: 'monster_$i',
          name: spec.name,
          spriteSheetPath: spec.sheet,
          isBoss: spec.boss,
          pathIndex: idx,
          worldX: center.dx,
          worldY: center.dy,
          maxHp: spec.hp,
          currentWord: word,
          options: _buildWordOptions(word),
        ),
      );
    }
    return spawned;
  }

  List<String> _buildWordOptions(LibraryWordItem target) {
    final distractors = _topicWords
        .where((w) => w.id != target.id && w.english != target.english)
        .map((w) => w.english)
        .toSet()
        .toList()
      ..shuffle(_random);

    final options = <String>[
      target.english,
      ...distractors.take(3),
    ];
    while (options.length < 4) {
      options.add('Word ${options.length + 1}');
    }
    options.shuffle(_random);
    return options;
  }

  HeroDirection? get _currentMoveDirection {
    if (_buttonDirection != null) return _buttonDirection;
    if (_heldKeys.contains(LogicalKeyboardKey.arrowUp) ||
        _heldKeys.contains(LogicalKeyboardKey.keyW)) {
      return HeroDirection.up;
    }
    if (_heldKeys.contains(LogicalKeyboardKey.arrowDown) ||
        _heldKeys.contains(LogicalKeyboardKey.keyS)) {
      return HeroDirection.down;
    }
    if (_heldKeys.contains(LogicalKeyboardKey.arrowLeft) ||
        _heldKeys.contains(LogicalKeyboardKey.keyA)) {
      return HeroDirection.left;
    }
    if (_heldKeys.contains(LogicalKeyboardKey.arrowRight) ||
        _heldKeys.contains(LogicalKeyboardKey.keyD)) {
      return HeroDirection.right;
    }
    return null;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    final map = _map;
    if (map == null || _isPaused || _isVictory || _isDefeat) return;

    bool dirty = false;

    // Monster idle animation
    _monsterAnimTimer += dt;
    if (_monsterAnimTimer >= 0.22) {
      _monsterAnimTimer = 0;
      _monsterFrame = (_monsterFrame + 1) % 4;
      dirty = true;
    }

    // Update floating damage texts
    if (_floatingTexts.isNotEmpty) {
      for (final ft in _floatingTexts) {
        ft.elapsed += dt;
      }
      _floatingTexts.removeWhere((ft) => ft.progress >= 1.0);
      dirty = true;
    }

    // Handle hero movement only when NOT locked in monster quiz combat
    final dir = _activeMonster == null ? _currentMoveDirection : null;
    if (dir != null) {
      if (_heroDirection != dir) {
        _heroDirection = dir;
        dirty = true;
      }

      final step = _moveSpeedPxPerSec * dt;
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

      final nextPos = _moveAlongPath(map, _heroX, _heroY, dx, dy);
      if (nextPos.dx != _heroX || nextPos.dy != _heroY) {
        _heroX = nextPos.dx;
        _heroY = nextPos.dy;
        _movedDuringHold = true;
        dirty = true;
      }

      _walkAnimTimer += dt;
      if (_walkAnimTimer >= 0.14) {
        _walkAnimTimer = 0;
        _heroFrame = (_heroFrame + 1) % 4;
        dirty = true;
      }

      _checkMonsterOrGoalEncounter(map);
    } else if (_heroFrame != 1) {
      _heroFrame = 1;
      _walkAnimTimer = 0;
      dirty = true;
    }

    if (dirty && mounted) {
      setState(() {});
    }
  }

  /// Constrains hero movement strictly to walkable path tiles with smooth corner nudge.
  Offset _moveAlongPath(
    LoadedBattleMap map,
    double x,
    double y,
    double dx,
    double dy,
  ) {
    final targetX = x + dx;
    final targetY = y + dy;
    if (_isFootprintOnPath(map, targetX, targetY)) {
      return Offset(targetX, targetY);
    }

    // Gentle corner assist toward tile center when turning into a perpendicular corridor.
    const nudge = 2.0;
    if (dy != 0) {
      if (_isFootprintOnPath(map, x + nudge, targetY)) {
        return Offset(x + nudge, targetY);
      }
      if (_isFootprintOnPath(map, x - nudge, targetY)) {
        return Offset(x - nudge, targetY);
      }
    }
    if (dx != 0) {
      if (_isFootprintOnPath(map, targetX, y + nudge)) {
        return Offset(targetX, y + nudge);
      }
      if (_isFootprintOnPath(map, targetX, y - nudge)) {
        return Offset(targetX, y - nudge);
      }
    }

    return Offset(x, y);
  }

  bool _isFootprintOnPath(LoadedBattleMap map, double cx, double cy) {
    const r = 6.0;
    return map.isWalkablePixel(cx, cy) &&
        map.isWalkablePixel(cx - r, cy - r) &&
        map.isWalkablePixel(cx + r, cy - r) &&
        map.isWalkablePixel(cx - r, cy + r) &&
        map.isWalkablePixel(cx + r, cy + r);
  }

  void _checkMonsterOrGoalEncounter(LoadedBattleMap map) {
    for (final monster in _monsters) {
      if (!monster.isAlive) continue;
      final dist = hypot(monster.worldX - _heroX, monster.worldY - _heroY);
      if (dist <= _monsterTriggerRadius) {
        _activeMonster = monster;
        _buttonDirection = null;
        _selectedOptionIndex = null;
        _lastAnswerCorrect = null;
        return;
      }
    }

    if (_monsters.every((m) => !m.isAlive)) {
      final goal = map.tileCenter(map.config.endTile);
      final distToGoal = hypot(goal.dx - _heroX, goal.dy - _heroY);
      if (distToGoal <= _goalTriggerRadius) {
        _isVictory = true;
        _buttonDirection = null;
        _coinsEarned += 200;
        _gemsEarned += 20;
        _expEarned += 100;
      }
    }
  }

  double hypot(double a, double b) => sqrt(a * a + b * b);

  void _onWordOptionSelected(int index) {
    final monster = _activeMonster;
    if (monster == null || _selectedOptionIndex != null) return;

    final picked = monster.options[index];
    final isCorrect = picked == monster.currentWord.english;

    setState(() {
      _selectedOptionIndex = index;
      _lastAnswerCorrect = isCorrect;

      if (isCorrect) {
        _correctAnswers++;
        final dmg = widget.hero.attack;
        monster.currentHp = max(0, monster.currentHp - dmg);
        _floatingTexts.add(
          _ActiveFloatingText(
            text: '-${dmg.toInt()}',
            color: AppColors.accentGold,
            worldX: monster.worldX,
            worldY: monster.worldY - 28,
          ),
        );
      } else {
        _wrongAnswers++;
        final rawDmg = monster.isBoss ? 220.0 : 170.0;
        final mitigated = max(90.0, rawDmg - (widget.hero.defense * 0.45));
        _heroHp = max(0, _heroHp - mitigated);
        _floatingTexts.add(
          _ActiveFloatingText(
            text: '-${mitigated.toInt()}',
            color: AppColors.error,
            worldX: _heroX,
            worldY: _heroY - 30,
          ),
        );
      }
    });

    Timer(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      setState(() {
        _selectedOptionIndex = null;
        _lastAnswerCorrect = null;

        if (_heroHp <= 0) {
          _isDefeat = true;
          _activeMonster = null;
          _expEarned += _correctAnswers * 5;
          return;
        }

        if (!monster.isAlive) {
          _coinsEarned += monster.isBoss ? 150 : 60;
          _gemsEarned += monster.isBoss ? 8 : 3;
          _expEarned += monster.isBoss ? 80 : 30;
          _activeMonster = null;
        } else {
          // Pick a fresh Spanish word for the next exchange.
          final candidates = _topicWords
              .where((w) => w.id != monster.currentWord.id)
              .toList();
          if (candidates.isNotEmpty) {
            final nextWord = candidates[_random.nextInt(candidates.length)];
            monster.currentWord = nextWord;
            monster.options = _buildWordOptions(nextWord);
          }
        }
      });
    });
  }

  void _retryBattle() {
    setState(() {
      _map = null;
      _loadError = null;
    });
    _initBattle();
  }

  void _handleDirectionButton(HeroDirection? dir) {
    final map = _map;
    if (dir != null) {
      _buttonDirection = dir;
      _movedDuringHold = false;
      return;
    }

    final previous = _buttonDirection;
    _buttonDirection = null;
    if (previous != null &&
        !_movedDuringHold &&
        map != null &&
        _activeMonster == null &&
        !_isVictory &&
        !_isDefeat) {
      const tapStep = 14.0;
      double dx = 0;
      double dy = 0;
      switch (previous) {
        case HeroDirection.up:
          dy = -tapStep;
        case HeroDirection.down:
          dy = tapStep;
        case HeroDirection.left:
          dx = -tapStep;
        case HeroDirection.right:
          dx = tapStep;
      }
      final nextPos = _moveAlongPath(map, _heroX, _heroY, dx, dy);
      setState(() {
        _heroDirection = previous;
        _heroX = nextPos.dx;
        _heroY = nextPos.dy;
        _heroFrame = (_heroFrame + 1) % 4;
        _checkMonsterOrGoalEncounter(map);
      });
    }
  }

  Future<void> _openInGameSettings() async {
    setState(() {
      _isPaused = true;
      _buttonDirection = null;
      _heldKeys.clear();
    });
    var openLibrary = false;
    final defeatedCount = _monsters.where((m) => !m.isAlive).length;
    final totalSessionReward = _monsters.fold<int>(
      200,
      (sum, m) => sum + (m.isBoss ? 150 : 60),
    );
    final totalSessionGems = _monsters.fold<int>(
      20,
      (sum, m) => sum + (m.isBoss ? 8 : 3),
    );
    final totalSessionExp = _monsters.fold<int>(
      100,
      (sum, m) => sum + (m.isBoss ? 80 : 30),
    );
    await showSettingsModal(
      context,
      inGame: true,
      mapName: _map?.config.displayName ?? 'Unknown Map',
      topicName: widget.topic.label,
      topicSpanishTitle: widget.topic.spanishTitle,
      monstersDefeated: defeatedCount,
      totalMonsters: _monsters.length,
      coinsEarned: _coinsEarned,
      gemsEarned: _gemsEarned,
      expEarned: _expEarned,
      totalSessionReward: totalSessionReward,
      totalSessionGems: totalSessionGems,
      totalSessionExp: totalSessionExp,
      onRestartPressed: _retryBattle,
      onLibraryPressed: () {
        openLibrary = true;
      },
      onLobbyPressed: () {
        Navigator.of(context).popUntil(
          (route) => route.isFirst || route.settings.name == AppRoutes.lobby,
        );
      },
    );
    if (openLibrary && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LibraryScreen(initialCategory: widget.topic),
        ),
      );
    }
    if (mounted) {
      setState(() {
        _isPaused = false;
        _lastElapsed = Duration.zero;
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    AudioService.instance.resumeLobbyMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final map = _map;
    final heroSheet = _heroSheet;

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundDark,
        body: Center(
          child: AppText(text: 'Failed to load map: $_loadError'),
        ),
      );
    }

    if (map == null || heroSheet == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundDark,
        body: Center(
          child: AppPaintedPanel(
            padding: ResponsiveUtils.paddingSymmetric(
              context,
              horizontal: 24,
              vertical: 16,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppColors.accentGold),
                SizedBox(width: ResponsiveUtils.width(context, 14)),
                AppText(
                  text: 'Preparing ${widget.topic.label} Adventure...',
                  fontSize: ResponsiveUtils.fontSize(context, 14),
                  fontWeight: FontWeight.bold,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final defeatedCount = _monsters.where((m) => !m.isAlive).length;
    final allDefeated = defeatedCount == _monsters.length;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          _heldKeys.add(event.logicalKey);
        } else if (event is KeyUpEvent) {
          _heldKeys.remove(event.logicalKey);
        }
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // TILED MAP + HERO + MONSTERS CANVAS
            CustomPaint(
              painter: BattleMapPainter(
                map: map,
                cameraX: _heroX,
                cameraY: _heroY,
                zoom: _zoom,
                heroX: _heroX,
                heroY: _heroY,
                heroDirection: _heroDirection,
                heroFrame: _heroFrame,
                heroSheet: heroSheet,
                heroLabel: '${widget.hero.name} Lv.${widget.hero.level}',
                heroHp: _heroHp,
                heroMaxHp: _heroMaxHp,
                monsters: _monsters,
                monsterSheets: _monsterSheets,
                monsterFrame: _monsterFrame,
                activeMonster: _activeMonster,
                floatingTexts: _floatingTexts
                    .map(
                      (ft) => FloatingDamageText(
                        text: ft.text,
                        color: ft.color,
                        worldX: ft.worldX,
                        worldY: ft.worldY,
                        progress: ft.progress,
                      ),
                    )
                    .toList(),
              ),
              child: const SizedBox.expand(),
            ),

            // TOP HUD
            Positioned(
              top: ResponsiveUtils.height(context, 10),
              left: ResponsiveUtils.width(context, 14),
              right: ResponsiveUtils.width(context, 14),
              height: ResponsiveUtils.height(context, 42),
              child: Row(
                children: [
                  AppPaintedPanel(
                    height: ResponsiveUtils.height(context, 38),
                    cornerLength: ResponsiveUtils.scale(context, 10),
                    borderWidth: ResponsiveUtils.scale(context, 2),
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.topic.icon,
                          color: widget.topic.accentColor,
                          size: ResponsiveUtils.scale(context, 16),
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 6)),
                        AppText(
                          text:
                              '${map.config.displayName}  •  ${widget.topic.label}',
                          fontSize: ResponsiveUtils.fontSize(context, 11.5),
                          fontWeight: FontWeight.bold,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  AppPaintedPanel(
                    height: ResponsiveUtils.height(context, 38),
                    cornerLength: ResponsiveUtils.scale(context, 10),
                    borderWidth: ResponsiveUtils.scale(context, 2),
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Center(
                      child: AppText(
                        text: allDefeated
                            ? 'Reach the FINISH!'
                            : 'Monsters: $defeatedCount/${_monsters.length}',
                        fontSize: ResponsiveUtils.fontSize(context, 11.5),
                        fontWeight: FontWeight.bold,
                        color: allDefeated
                            ? AppColors.accentGold
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(width: ResponsiveUtils.width(context, 8)),
                  AppImageButton(
                    imagePath: AssetPaths.settingsButton,
                    height: ResponsiveUtils.height(context, 34),
                    onPressed: _openInGameSettings,
                  ),
                ],
              ),
            ),

            // BOTTOM CONTROLS: D-PAD OR 4 WORD OPTIONS
            if (!_isVictory && !_isDefeat)
              GameplayControls(
                activeMonster: _activeMonster,
                selectedOptionIndex: _selectedOptionIndex,
                lastAnswerCorrect: _lastAnswerCorrect,
                onDirectionChanged: _handleDirectionButton,
                onOptionSelected: _onWordOptionSelected,
              ),

            // VICTORY / DEFEAT BANNER OVERLAY
            if (_isVictory || _isDefeat)
              GameplayEndOverlay(
                isVictory: _isVictory,
                mapName: map.config.displayName,
                topicName: widget.topic.label,
                monstersDefeated: defeatedCount,
                totalMonsters: _monsters.length,
                correctAnswers: _correctAnswers,
                wrongAnswers: _wrongAnswers,
                coinsEarned: _coinsEarned,
                gemsEarned: _gemsEarned,
                expEarned: _expEarned,
                onRetryPressed: _retryBattle,
                onLobbyPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/lobby');
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ActiveFloatingText {
  static const double duration = 0.75;

  final String text;
  final Color color;
  final double worldX;
  final double worldY;
  double elapsed = 0;

  _ActiveFloatingText({
    required this.text,
    required this.color,
    required this.worldX,
    required this.worldY,
  });

  double get progress => (elapsed / duration).clamp(0.0, 1.0);
}
