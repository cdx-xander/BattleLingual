import 'dart:async';
import 'dart:math';

import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/models/battle_monster.dart';
import 'package:battlelingual/features/gameplay/models/hero_direction.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:battlelingual/features/gameplay/models/topic_run_progress.dart';
import 'package:battlelingual/features/gameplay/services/tiled_map_loader.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/services/library_tts_service.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Holds combat effects emitted by [GameplayController] into [BattleFlameGame].
typedef AttackVisualCallback = void Function({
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
});

/// Simple, readable controller owning battle state, rotating word deck,
/// challenge modes, spaced review updates, rewards, and TTS playback.
class GameplayController extends ChangeNotifier {
  static const double monsterTriggerRadius = 90.0;
  static const double goalTriggerRadius = 42.0;

  final LobbyHero hero;
  final LibraryCategory topic;
  final String? topicId;
  final BattleMapConfig? fixedMap;
  final TopicRunProgress? resumeProgress;

  final Random _random = Random();
  final LibraryTtsService _ttsService;
  final Set<LogicalKeyboardKey> _heldKeys = {};

  LoadedBattleMap? _map;
  String? _loadError;
  int _currentMapIndex = 0;
  List<LibraryWordItem> _topicWords = [];
  List<LibraryWordItem> _wordDeck = [];
  int _wordCursor = 0;
  final List<String> _recentWordIds = [];
  final Map<String, int> _missedWordCounts = {};
  final Map<String, PracticedWordSummary> _practicedWords = {};

  List<BattleMonster> _monsters = [];
  BattleMonster? _activeMonster;
  List<BattleCheckpoint> _checkpoints = [];
  BattleCheckpoint? _activeCheckpoint;
  int _reachedFlagIndex = -1;

  double _heroX = 0;
  double _heroY = 0;
  double _heroHp = 100;
  late final double _heroMaxHp;

  HeroDirection? _buttonDirection;
  bool _movedDuringHold = false;
  int? _selectedOptionIndex;
  bool? _lastAnswerCorrect;
  String? _speakingMonsterId;
  Timer? _resolveAnswerTimer;
  bool _disposed = false;

  bool _isPaused = false;
  bool _isCheckpointReached = false;
  bool _isVictory = false;
  bool _isDefeat = false;
  bool _outcomeRecorded = false;

  int _coinsEarned = 0;
  int _gemsEarned = 0;
  int _expEarned = 0;
  int _correctAnswers = 0;
  int _wrongAnswers = 0;
  int _currentStreak = 0;
  int _bestRunStreak = 0;

  AttackVisualCallback? onCombatEffect;
  VoidCallback? onHeroAttackAnim;
  VoidCallback? onHeroRespawn;
  VoidCallback? onBattleReset;
  bool Function(BattleMonster monster)? isMonsterVisibleOnScreen;

  GameplayController({
    required this.hero,
    this.topic = LibraryCategory.greetings,
    this.topicId,
    this.fixedMap,
    this.resumeProgress,
    @visibleForTesting LibraryTtsService? ttsService,
  }) : _ttsService = ttsService ?? LibraryTtsService() {
    _heroMaxHp = hero.health;
    _heroHp = _heroMaxHp;

    _ttsService.onComplete = () {
      _speakingMonsterId = null;
      _safeNotify();
    };
    _ttsService.onError = (_) {
      _speakingMonsterId = null;
      _safeNotify();
    };

    AudioService.instance.startGameplayAmbience();
  }

  String get effectiveTopicId =>
      (topicId != null && topicId!.trim().isNotEmpty)
          ? topicId!.trim()
          : topic.name;
  LibraryTopic get resolvedTopic =>
      GameStateService.instance.topicById(effectiveTopicId);
  LoadedBattleMap? get map => _map;
  String? get loadError => _loadError;
  int get currentMapIndex => _currentMapIndex;
  String get nextMapName =>
      battleMapConfigs[(_currentMapIndex + 1) % battleMapConfigs.length]
          .displayName;
  List<BattleMonster> get monsters => _monsters;
  BattleMonster? get activeMonster => _activeMonster;
  List<BattleCheckpoint> get checkpoints => _checkpoints;
  BattleCheckpoint? get activeCheckpoint => _activeCheckpoint;
  int get reachedFlagIndex => _reachedFlagIndex;
  bool get hasReachedFlag => _reachedFlagIndex >= 0;
  String get currentRespawnLabel =>
      _reachedFlagIndex >= 0 && _reachedFlagIndex < _checkpoints.length
          ? _checkpoints[_reachedFlagIndex].label
          : 'Start';
  double get effectiveMonsterTriggerRadius => monsterTriggerRadius;
  double get heroX => _heroX;
  double get heroY => _heroY;
  double get heroHp => _heroHp;
  double get heroMaxHp => _heroMaxHp;
  HeroDirection? get buttonDirection => _buttonDirection;
  bool get movedDuringHold => _movedDuringHold;
  int? get selectedOptionIndex => _selectedOptionIndex;
  bool? get lastAnswerCorrect => _lastAnswerCorrect;
  String? get speakingMonsterId => _speakingMonsterId;
  bool get isPaused => _isPaused;
  bool get isCheckpointReached => _isCheckpointReached;
  bool get isVictory => _isVictory;
  bool get isDefeat => _isDefeat;
  bool get isOverlayOpen => _isVictory || _isCheckpointReached || _isDefeat;
  int get coinsEarned => _coinsEarned;
  int get gemsEarned => _gemsEarned;
  int get expEarned => _expEarned;
  int get correctAnswers => _correctAnswers;
  int get wrongAnswers => _wrongAnswers;
  Map<String, int> get missedWordCounts => Map.unmodifiable(_missedWordCounts);
  int get defeatedCount => _monsters.where((m) => !m.isAlive).length;
  bool get allMonstersDefeated =>
      _monsters.isNotEmpty && defeatedCount == _monsters.length;

  /// Words practiced in this session, with missed words ordered first for quick review.
  List<PracticedWordSummary> get practicedWordsSummary {
    final list = _practicedWords.values.toList();
    list.sort((a, b) {
      if (a.wrongCount != b.wrongCount) {
        return b.wrongCount.compareTo(a.wrongCount);
      }
      return b.correctCount.compareTo(a.correctCount);
    });
    return list;
  }

  int get totalSessionReward =>
      _monsters.fold<int>(200, (sum, m) => sum + (m.isBoss ? 150 : 60)) +
      _checkpoints.length * 75;
  int get totalSessionGems =>
      _monsters.fold<int>(20, (sum, m) => sum + (m.isBoss ? 8 : 3)) +
      _checkpoints.length * 4;
  int get totalSessionExp =>
      _monsters.fold<int>(100, (sum, m) => sum + (m.isBoss ? 80 : 30)) +
      _checkpoints.length * 40;

  HeroDirection? get activeMoveDirection {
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

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> startBattle({
    TopicRunProgress? resume,
    int? overrideMapIndex,
    bool preserveMissedWords = false,
    bool resetSessionTotals = true,
  }) async {
    _resolveAnswerTimer?.cancel();
    _resolveAnswerTimer = null;
    _map = null;
    _loadError = null;
    _activeMonster = null;
    _activeCheckpoint = null;
    _isCheckpointReached = false;
    _selectedOptionIndex = null;
    _lastAnswerCorrect = null;
    _isPaused = false;
    _isVictory = false;
    _isDefeat = false;
    _outcomeRecorded = false;
    _recentWordIds.clear();
    _practicedWords.clear();
    _heroHp = _heroMaxHp;

    final effectiveResume = resume ?? resumeProgress;
    if (resetSessionTotals) {
      if (effectiveResume != null) {
        _missedWordCounts
          ..clear()
          ..addAll(effectiveResume.missedWordCounts);
        _coinsEarned = effectiveResume.coinsEarned;
        _gemsEarned = effectiveResume.gemsEarned;
        _expEarned = effectiveResume.expEarned;
        _correctAnswers = effectiveResume.correctAnswers;
        _wrongAnswers = effectiveResume.wrongAnswers;
        _bestRunStreak = effectiveResume.bestStreak;
        _currentStreak = 0;
      } else {
        if (!preserveMissedWords) {
          _missedWordCounts.clear();
        }
        _coinsEarned = 0;
        _gemsEarned = 0;
        _expEarned = 0;
        _correctAnswers = 0;
        _wrongAnswers = 0;
        _currentStreak = 0;
        _bestRunStreak = 0;
      }
    }
    _safeNotify();

    try {
      late final BattleMapConfig config;
      if (overrideMapIndex != null) {
        _currentMapIndex = overrideMapIndex % battleMapConfigs.length;
        config = battleMapConfigs[_currentMapIndex];
      } else if (fixedMap != null) {
        config = fixedMap!;
        final foundIdx =
            battleMapConfigs.indexWhere((m) => m.id == config.id);
        _currentMapIndex = foundIdx >= 0 ? foundIdx : 0;
      } else if (effectiveResume != null) {
        _currentMapIndex =
            effectiveResume.mapIndex.clamp(0, battleMapConfigs.length - 1);
        config = battleMapConfigs[_currentMapIndex];
      } else {
        // Default campaign starts on the easiest, cleanest design map (`grass_meadow`).
        _currentMapIndex = 0;
        config = battleMapConfigs.first;
      }

      final loaded = await TiledMapLoader.load(config);
      unawaited(AudioService.instance.preloadGameplaySfx(heroId: hero.id));
      unawaited(
        AudioService.instance.startGameplayAmbience(
          mapAmbiencePath: config.ambienceAssetPath,
        ),
      );

      // Build smart battle deck: session missed words first, then due/spaced review words.
      final orderedByReview =
          GameStateService.instance.wordsForTopic(effectiveTopicId);
      _topicWords = orderedByReview.isNotEmpty
          ? orderedByReview
          : defaultSpanishLibraryWords
              .where((w) => w.effectiveTopicId == effectiveTopicId)
              .toList();
      _rebuildWordDeck();

      final spawn = loaded.corridorCenter(config.startTile);
      _map = loaded;
      _reachedFlagIndex = -1;
      _heroX = spawn.dx;
      _heroY = spawn.dy;
      _spawnMonstersAndCheckpoints(loaded);

      // Restore checkpoint/flag & defeated monsters when resuming mid-map.
      if (effectiveResume != null &&
          !effectiveResume.readyForNextMap &&
          effectiveResume.mapIndex == _currentMapIndex) {
        final defeatedSet = effectiveResume.defeatedMonsterIds.toSet();
        for (final m in _monsters) {
          if (defeatedSet.contains(m.id)) {
            m.currentHp = 0;
            m.defeatAnimElapsed = 99.0;
          }
        }
        _reachedFlagIndex =
            effectiveResume.reachedFlagIndex.clamp(-1, _checkpoints.length - 1);
        for (int i = 0; i <= _reachedFlagIndex; i++) {
          _checkpoints[i].reached = true;
        }
        if (_reachedFlagIndex >= 0) {
          final flag = _checkpoints[_reachedFlagIndex];
          _heroX = flag.worldX;
          _heroY = flag.worldY;
        }
        _prioritizeMissedWordsOnAliveMonsters();
      }

      onBattleReset?.call();
      _safeNotify();
    } catch (e) {
      _loadError = e.toString();
      _safeNotify();
    }
  }

  /// Closes a mid-map Checkpoint Flag Victory overlay and lets the hero continue
  /// exploring the remainder of the current map.
  void continueAfterCheckpoint() {
    if (!_isCheckpointReached) return;
    _isCheckpointReached = false;
    _activeCheckpoint = null;
    _buttonDirection = null;
    _heldKeys.clear();
    _prioritizeMissedWordsOnAliveMonsters();
    unawaited(saveRunSnapshot());
    _safeNotify();
  }

  /// Advances cleanly to the next map in `battleMapConfigs` after finishing a map.
  Future<void> advanceToNextMap() async {
    unawaited(AudioService.instance.playWind());
    final nextIndex = (_currentMapIndex + 1) % battleMapConfigs.length;
    await startBattle(
      overrideMapIndex: nextIndex,
      preserveMissedWords: true,
      resetSessionTotals: false,
    );
    unawaited(
      GameStateService.instance.saveTopicRunProgress(
        TopicRunProgress(
          topicId: effectiveTopicId,
          mapIndex: _currentMapIndex,
          reachedFlagIndex: -1,
          defeatedMonsterIds: const [],
          missedWordCounts: Map<String, int>.from(_missedWordCounts),
          coinsEarned: _coinsEarned,
          gemsEarned: _gemsEarned,
          expEarned: _expEarned,
          correctAnswers: _correctAnswers,
          wrongAnswers: _wrongAnswers,
          bestStreak: _bestRunStreak,
          readyForNextMap: true,
        ),
      ),
    );
  }

  /// Respawns the hero on the same map at the previous reached flag (or Start)
  /// with full HP and prioritizes missed words on remaining monsters.
  void continueFromLastFlag() {
    final map = _map;
    if (map == null || !_isDefeat) return;

    _isDefeat = false;
    _outcomeRecorded = false;
    _activeMonster = null;
    _selectedOptionIndex = null;
    _lastAnswerCorrect = null;
    _buttonDirection = null;
    _heldKeys.clear();
    _heroHp = _heroMaxHp;

    if (_reachedFlagIndex >= 0 && _reachedFlagIndex < _checkpoints.length) {
      final flag = _checkpoints[_reachedFlagIndex];
      _heroX = flag.worldX;
      _heroY = flag.worldY;
    } else {
      final spawn = map.corridorCenter(map.config.startTile);
      _heroX = spawn.dx;
      _heroY = spawn.dy;
    }

    _rebuildWordDeck();
    _prioritizeMissedWordsOnAliveMonsters();
    onHeroRespawn?.call();
    unawaited(AudioService.instance.playPlusHp());
    unawaited(saveRunSnapshot());
    _safeNotify();
  }

  Future<void> saveRunSnapshot({bool force = false}) async {
    if (_map == null) return;
    final defeatedIds =
        _monsters.where((m) => !m.isAlive).map((m) => m.id).toList();
    final progress = TopicRunProgress(
      topicId: effectiveTopicId,
      mapIndex: _isVictory
          ? (_currentMapIndex + 1) % battleMapConfigs.length
          : _currentMapIndex,
      reachedFlagIndex: _isVictory ? -1 : _reachedFlagIndex,
      defeatedMonsterIds: _isVictory ? const [] : defeatedIds,
      missedWordCounts: Map<String, int>.from(_missedWordCounts),
      coinsEarned: _coinsEarned,
      gemsEarned: _gemsEarned,
      expEarned: _expEarned,
      correctAnswers: _correctAnswers,
      wrongAnswers: _wrongAnswers,
      bestStreak: _bestRunStreak,
      readyForNextMap: _isVictory,
    );
    if (force || progress.hasProgress) {
      await GameStateService.instance.saveTopicRunProgress(progress);
    }
  }

  void _rebuildWordDeck() {
    if (_topicWords.isEmpty) {
      _wordDeck = [];
      _wordCursor = 0;
      return;
    }

    // Order missed words first (highest miss count first), then due/shuffled words.
    final sorted = List<LibraryWordItem>.from(_topicWords);
    final missed = sorted
        .where((w) => (_missedWordCounts[w.id] ?? 0) > 0)
        .toList()
      ..sort(
        (a, b) => (_missedWordCounts[b.id] ?? 0)
            .compareTo(_missedWordCounts[a.id] ?? 0),
      );
    final others =
        sorted.where((w) => (_missedWordCounts[w.id] ?? 0) == 0).toList();

    final dueTail = others.length > 1 ? others.sublist(1) : <LibraryWordItem>[];
    dueTail.shuffle(_random);
    final remainingOrdered = [
      if (others.isNotEmpty) others.first,
      ...dueTail,
    ];

    final deck = <LibraryWordItem>[...missed, ...remainingOrdered];
    // Append extra spaced repetitions for missed words so they appear more often
    // without triggering back-to-back identical words.
    if (missed.isNotEmpty && _topicWords.length >= 3) {
      for (final word in missed) {
        final repeats = min(2, _missedWordCounts[word.id] ?? 1);
        for (int r = 0; r < repeats; r++) {
          deck.add(word);
          if (remainingOrdered.isNotEmpty) {
            deck.add(remainingOrdered[r % remainingOrdered.length]);
          }
        }
      }
    }

    _wordDeck = deck;
    _wordCursor = 0;
  }

  LibraryWordItem _drawNextWord({String? excludeWordId}) {
    if (_wordDeck.isEmpty) {
      _rebuildWordDeck();
    }
    if (_wordDeck.isEmpty) {
      return defaultSpanishLibraryWords.first;
    }
    final avoidRecent =
        _topicWords.length >= 3 ? _recentWordIds.toSet() : <String>{};

    // Pass 1: avoid both immediate word and last 2 drawn words so streaks stay diverse.
    for (int attempt = 0; attempt < _wordDeck.length; attempt++) {
      if (_wordCursor >= _wordDeck.length) {
        _rebuildWordDeck();
      }
      final candidate = _wordDeck[_wordCursor++];
      if (_wordDeck.length == 1 ||
          (candidate.id != excludeWordId && !avoidRecent.contains(candidate.id))) {
        _rememberWord(candidate.id);
        return candidate;
      }
    }

    // Pass 2: allow anything except exact excludeWordId.
    for (int attempt = 0; attempt < _wordDeck.length; attempt++) {
      if (_wordCursor >= _wordDeck.length) {
        _wordCursor = 0;
      }
      final candidate = _wordDeck[_wordCursor++];
      if (_wordDeck.length == 1 || candidate.id != excludeWordId) {
        _rememberWord(candidate.id);
        return candidate;
      }
    }
    return _wordDeck.first;
  }

  void _rememberWord(String wordId) {
    _recentWordIds.add(wordId);
    if (_recentWordIds.length > 2) {
      _recentWordIds.removeAt(0);
    }
  }

  void _prioritizeMissedWordsOnAliveMonsters() {
    if (_missedWordCounts.isEmpty) return;
    final missedWords = _topicWords
        .where((w) => (_missedWordCounts[w.id] ?? 0) > 0)
        .toList()
      ..sort(
        (a, b) => (_missedWordCounts[b.id] ?? 0)
            .compareTo(_missedWordCounts[a.id] ?? 0),
      );
    if (missedWords.isEmpty) return;

    int cursor = 0;
    for (final monster in _monsters) {
      if (!monster.isAlive) continue;
      final word = missedWords[cursor % missedWords.length];
      cursor++;
      monster.currentWord = word;
      monster.hasMissedCurrentWord = false;
      monster.options = buildWordOptions(word, monster.challengeMode);
    }
  }

  void _spawnMonstersAndCheckpoints(LoadedBattleMap map) {
    final path = map.orderedPath;
    if (path.length < 6) {
      _monsters = [];
      _checkpoints = [];
      return;
    }

    // Balanced 4-stretch cadence: 3 monsters before each flag + 3-monster final stretch (12 total, 3 flags).
    const monsterFractions = [
      0.07,
      0.13,
      0.20,
      0.32,
      0.38,
      0.45,
      0.57,
      0.63,
      0.70,
      0.82,
      0.88,
      0.94,
    ];
    const checkpointFractions = [0.26, 0.51, 0.76];

    const names = [
      'Tome Imp',
      'Hex Folio',
      'Obsidian Tome',
      'Curse Book',
      'Crimson Scroll',
      'Grimoire',
      'Runic Codex',
      'Elder Lexicon',
      'Cinder Folio',
      'Spellbound Atlas',
      'Arcane Compendium',
    ];
    const hps = [
      300.0,
      310.0,
      320.0,
      340.0,
      350.0,
      360.0,
      370.0,
      380.0,
      390.0,
      400.0,
      420.0,
    ];
    const modes = [
      MonsterChallengeMode.spanishToEnglish,
      MonsterChallengeMode.spanishToEnglish,
      MonsterChallengeMode.englishToSpanish,
      MonsterChallengeMode.spanishToEnglish,
      MonsterChallengeMode.englishToSpanish,
      MonsterChallengeMode.listening,
      MonsterChallengeMode.spanishToEnglish,
      MonsterChallengeMode.englishToSpanish,
      MonsterChallengeMode.listening,
      MonsterChallengeMode.englishToSpanish,
      MonsterChallengeMode.listening,
    ];

    final spawned = <BattleMonster>[];
    for (int i = 0; i < monsterFractions.length; i++) {
      final isBoss = i == monsterFractions.length - 1;
      final idx =
          (path.length * monsterFractions[i]).round().clamp(2, path.length - 3);
      final tile = path[idx];
      final center = map.corridorCenter(tile, margin: isBoss ? 22.0 : 18.0);
      final word = _drawNextWord();
      final mode = isBoss
          ? MonsterChallengeMode.listening
          : modes[i % modes.length];
      final name = isBoss ? 'Arch Grimoire' : names[i % names.length];
      final hp = isBoss ? 480.0 : hps[i % hps.length];

      spawned.add(
        BattleMonster(
          id: 'monster_$i',
          name: name,
          standSheetPath: isBoss
              ? AssetPaths.bossMonsterStandSheet
              : AssetPaths.miniMonsterStandSheet,
          defeatedSheetPath: isBoss
              ? AssetPaths.bossMonsterDefeatedSheet
              : AssetPaths.miniMonsterDefeatedSheet,
          isBoss: isBoss,
          challengeMode: mode,
          pathIndex: idx,
          worldX: center.dx,
          worldY: center.dy,
          maxHp: hp,
          currentWord: word,
          options: buildWordOptions(word, mode),
        ),
      );
    }

    final flags = <BattleCheckpoint>[];
    for (int c = 0; c < checkpointFractions.length; c++) {
      final idx = (path.length * checkpointFractions[c])
          .round()
          .clamp(3, path.length - 4);
      final center = map.corridorCenter(path[idx]);
      flags.add(
        BattleCheckpoint(
          index: c,
          label: 'Flag ${c + 1}',
          pathIndex: idx,
          worldX: center.dx,
          worldY: center.dy,
        ),
      );
    }

    _monsters = spawned;
    _checkpoints = flags;
  }

  List<String> buildWordOptions(
    LibraryWordItem target,
    MonsterChallengeMode mode,
  ) {
    final useSpanishOptions = mode == MonsterChallengeMode.englishToSpanish;
    final targetLabel = useSpanishOptions ? target.spanish : target.english;

    final distractors = _topicWords
        .where((w) => w.id != target.id)
        .map((w) => useSpanishOptions ? w.spanish : w.english)
        .where((label) => label != targetLabel && label.trim().isNotEmpty)
        .toSet()
        .toList()
      ..shuffle(_random);

    final options = <String>[
      targetLabel,
      ...distractors.take(3),
    ];
    while (options.length < 4) {
      options.add('Word ${options.length + 1}');
    }
    options.shuffle(_random);
    return options;
  }

  void handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      _heldKeys.add(event.logicalKey);
    } else if (event is KeyUpEvent) {
      _heldKeys.remove(event.logicalKey);
    }
  }

  void setButtonDirection(HeroDirection? dir) {
    if (dir != null) {
      _buttonDirection = dir;
      _movedDuringHold = false;
      return;
    }

    final previous = _buttonDirection;
    _buttonDirection = null;
    if (previous != null &&
        !_movedDuringHold &&
        _map != null &&
        _activeMonster == null &&
        !_isCheckpointReached &&
        !_isVictory &&
        !_isDefeat &&
        !_isPaused) {
      const subStep = 7.0;
      double dx = 0;
      double dy = 0;
      switch (previous) {
        case HeroDirection.up:
          dy = -subStep;
        case HeroDirection.down:
          dy = subStep;
        case HeroDirection.left:
          dx = -subStep;
        case HeroDirection.right:
          dx = subStep;
      }
      var nextPos = moveAlongPath(_heroX, _heroY, dx, dy);
      nextPos = moveAlongPath(nextPos.dx, nextPos.dy, dx, dy);
      _heroX = nextPos.dx;
      _heroY = nextPos.dy;
      checkMonsterOrGoalEncounter();
      _safeNotify();
    }
  }

  void updateHeroWorldPos(double x, double y, {required bool moved}) {
    final map = _map;
    if (map != null && !map.isFootprintWalkable(x, y, margin: 17.0)) {
      final clamped = map.clampCenterToPath(x, y, margin: 17.0);
      _heroX = clamped.dx;
      _heroY = clamped.dy;
    } else {
      _heroX = x;
      _heroY = y;
    }
    if (moved) _movedDuringHold = true;
    checkMonsterOrGoalEncounter();
  }

  /// Constrains hero movement strictly to walkable path tiles with smooth corner glide.
  Offset moveAlongPath(double x, double y, double dx, double dy) {
    final map = _map;
    if (map == null) return Offset(x, y);

    final targetX = x + dx;
    final targetY = y + dy;
    if (_isFootprintOnPath(map, targetX, targetY)) {
      return Offset(targetX, targetY);
    }

    const nudges = [3.5, 7.0, 11.0, 15.0];
    if (dy != 0) {
      for (final nudge in nudges) {
        if (_isFootprintOnPath(map, x + nudge, targetY)) {
          return Offset(x + nudge, targetY);
        }
        if (_isFootprintOnPath(map, x - nudge, targetY)) {
          return Offset(x - nudge, targetY);
        }
      }
    }
    if (dx != 0) {
      for (final nudge in nudges) {
        if (_isFootprintOnPath(map, targetX, y + nudge)) {
          return Offset(targetX, y + nudge);
        }
        if (_isFootprintOnPath(map, targetX, y - nudge)) {
          return Offset(targetX, y - nudge);
        }
      }
    }

    return Offset(x, y);
  }

  bool _isFootprintOnPath(LoadedBattleMap map, double cx, double cy) {
    return map.isFootprintWalkable(cx, cy, margin: 17.0);
  }

  bool _isMonsterOnScreen(BattleMonster monster) {
    final check = isMonsterVisibleOnScreen;
    return check == null ? true : check(monster);
  }

  bool _canHearMonsterVoice(BattleMonster monster, {bool allowDefeated = false}) {
    if (_disposed || _isPaused || isOverlayOpen) return false;
    if (!allowDefeated && !monster.isAlive) return false;
    return _isMonsterOnScreen(monster);
  }

  void checkMonsterOrGoalEncounter() {
    final map = _map;
    if (map == null || _activeMonster != null || isOverlayOpen || _isPaused) {
      return;
    }

    final triggerRadius = effectiveMonsterTriggerRadius;
    for (final monster in _monsters) {
      if (!monster.isAlive) continue;
      final dist = _hypot(monster.worldX - _heroX, monster.worldY - _heroY);
      if (dist <= triggerRadius) {
        _activeMonster = monster;
        _buttonDirection = null;
        _selectedOptionIndex = null;
        _lastAnswerCorrect = null;
        if (_canHearMonsterVoice(monster)) {
          unawaited(
            AudioService.instance.playMonsterEncounter(isBoss: monster.isBoss),
          );
        }
        _safeNotify();
        if (monster.challengeMode == MonsterChallengeMode.listening &&
            _canHearMonsterVoice(monster)) {
          unawaited(speakMonsterWord(monster));
        }
        return;
      }
    }

    // Check mid-map checkpoint flags once all monsters ahead of that flag are defeated.
    for (final flag in _checkpoints) {
      if (flag.reached) continue;
      final stretchCleared = _monsters
          .where((m) => m.pathIndex <= flag.pathIndex)
          .every((m) => !m.isAlive);
      if (!stretchCleared) continue;

      final distToFlag = _hypot(flag.worldX - _heroX, flag.worldY - _heroY);
      if (distToFlag <= goalTriggerRadius) {
        flag.reached = true;
        _reachedFlagIndex = flag.index;
        _activeCheckpoint = flag;
        _isCheckpointReached = true;
        _buttonDirection = null;
        _heldKeys.clear();
        _coinsEarned += 75;
        _gemsEarned += 4;
        _expEarned += 40;
        unawaited(stopSpeaking());
        unawaited(AudioService.instance.playVictory());
        unawaited(saveRunSnapshot(force: true));
        _safeNotify();
        return;
      }
    }

    if (allMonstersDefeated) {
      final goal = map.corridorCenter(map.config.endTile);
      final distToGoal = _hypot(goal.dx - _heroX, goal.dy - _heroY);
      if (distToGoal <= goalTriggerRadius) {
        _isVictory = true;
        _buttonDirection = null;
        _coinsEarned += 200;
        _gemsEarned += 20;
        _expEarned += 100;
        unawaited(stopSpeaking());
        unawaited(AudioService.instance.playVictory());
        _persistBattleOutcome(map, isVictory: true);
        unawaited(saveRunSnapshot(force: true));
        _safeNotify();
      }
    }
  }

  double _hypot(double a, double b) => sqrt(a * a + b * b);

  ({Color primary, Color secondary}) get _heroPowerColors {
    switch (hero.id) {
      case 'ryo':
        return (
          primary: const Color(0xFFFDE047),
          secondary: const Color(0xFFF97316),
        );
      case 'raven':
        return (
          primary: const Color(0xFFFDE047),
          secondary: const Color(0xFFEF4444),
        );
      default:
        return (
          primary: const Color(0xFFFDE047),
          secondary: const Color(0xFF38BDF8),
        );
    }
  }

  void selectWordOption(int index) {
    final monster = _activeMonster;
    if (monster == null || _selectedOptionIndex != null) return;

    final picked = monster.options[index];
    final answeredWord = monster.currentWord;
    final isCorrect = picked == monster.correctOptionText;
    final wasAliveBefore = monster.isAlive;

    AudioService.instance.playSelect();

    _selectedOptionIndex = index;
    _lastAnswerCorrect = isCorrect;

    final prevSummary = _practicedWords[answeredWord.id] ??
        PracticedWordSummary(word: answeredWord);
    _practicedWords[answeredWord.id] =
        prevSummary.increment(isCorrect: isCorrect);

    if (isCorrect) {
      _correctAnswers++;
      _currentStreak++;
      if (_currentStreak > _bestRunStreak) {
        _bestRunStreak = _currentStreak;
      }

      onHeroAttackAnim?.call();
      final dmg = hero.attack;
      final monsterVisible = _canHearMonsterVoice(monster);
      monster.currentHp = max(0, monster.currentHp - dmg);
      unawaited(AudioService.instance.playHeroAttack());
      if (monsterVisible) {
        if (!monster.isAlive) {
          unawaited(AudioService.instance.playMonsterDefeated());
        } else {
          unawaited(AudioService.instance.playMonsterHit());
        }
      }
      final colors = _heroPowerColors;
      onCombatEffect?.call(
        startX: _heroX,
        startY: _heroY - 6,
        endX: monster.worldX,
        endY: monster.worldY - 6,
        primaryColor: colors.primary,
        secondaryColor: colors.secondary,
        floatingText: '-${dmg.toInt()}',
        textColor: AppColors.accentGold,
        textFontSize: 12.5,
        isHeroAttack: true,
        isBoss: monster.isBoss,
      );
    } else {
      _wrongAnswers++;
      _currentStreak = 0;
      monster.hasMissedCurrentWord = true;
      _missedWordCounts[answeredWord.id] =
          (_missedWordCounts[answeredWord.id] ?? 0) + 1;
      _rebuildWordDeck();

      final rawDmg = monster.isBoss ? 220.0 : 170.0;
      final mitigated = max(90.0, rawDmg - (hero.defense * 0.45));
      _heroHp = max(0, _heroHp - mitigated);
      if (_canHearMonsterVoice(monster)) {
        unawaited(AudioService.instance.playMonsterAttack());
        unawaited(
          AudioService.instance.playHeroDamageReaction(isBoss: monster.isBoss),
        );
      }

      onCombatEffect?.call(
        startX: monster.worldX,
        startY: monster.worldY - 6,
        endX: _heroX,
        endY: _heroY - 4,
        primaryColor: const Color(0xFFFEF3C7),
        secondaryColor: monster.isBoss
            ? AppColors.highlightMagenta
            : AppColors.error,
        floatingText: 'damage taken -${mitigated.toInt()}',
        textColor: const Color(0xFFFF6B6B),
        textFontSize: 8.5,
        isHeroAttack: false,
        isBoss: monster.isBoss,
      );

      if (monster.showSpeakerButton && _canHearMonsterVoice(monster)) {
        unawaited(speakMonsterWord(monster));
      }
    }

    _safeNotify();

    final defeatedThisTurn = wasAliveBefore && !monster.isAlive;
    unawaited(
      GameStateService.instance.recordInBattleAnswer(
        word: answeredWord,
        isCorrect: isCorrect,
        currentStreak: _currentStreak,
        defeatedMonster: defeatedThisTurn,
      ),
    );

    _resolveAnswerTimer?.cancel();
    _resolveAnswerTimer = Timer(const Duration(milliseconds: 380), () {
      _selectedOptionIndex = null;
      _lastAnswerCorrect = null;

      if (_heroHp <= 0) {
        _isDefeat = true;
        _activeMonster = null;
        _expEarned += _correctAnswers * 5;
        unawaited(stopSpeaking());
        unawaited(AudioService.instance.playGameOver());
        final currentMap = _map;
        if (currentMap != null) {
          _persistBattleOutcome(currentMap, isVictory: false);
        }
        unawaited(saveRunSnapshot());
        _safeNotify();
        return;
      }

      if (!monster.isAlive) {
        _coinsEarned += monster.isBoss ? 150 : 60;
        _gemsEarned += monster.isBoss ? 8 : 3;
        _expEarned += monster.isBoss ? 80 : 30;
        _activeMonster = null;
        unawaited(saveRunSnapshot());
      } else if (isCorrect) {
        final nextWord = _drawNextWord(excludeWordId: monster.currentWord.id);
        monster.currentWord = nextWord;
        monster.hasMissedCurrentWord = false;
        monster.options = buildWordOptions(nextWord, monster.challengeMode);
        if (monster.challengeMode == MonsterChallengeMode.listening &&
            _canHearMonsterVoice(monster)) {
          unawaited(speakMonsterWord(monster));
        }
      }
      _safeNotify();
    });
  }

  Future<void> speakMonsterWord(BattleMonster monster) async {
    if (!_canHearMonsterVoice(monster)) {
      if (_speakingMonsterId != null) {
        await stopSpeaking();
      }
      return;
    }
    _speakingMonsterId = monster.id;
    _safeNotify();
    await _ttsService.speak(monster.currentWord.spanish);
  }

  /// Stops active monster speech output cleanly.
  Future<void> stopSpeaking() async {
    if (_speakingMonsterId != null) {
      _speakingMonsterId = null;
      _safeNotify();
    }
    await _ttsService.stop();
  }

  /// Immediately silences any monster voice if that monster moves off-screen.
  void stopSpeakingIfOffscreen() {
    final id = _speakingMonsterId;
    if (id == null) return;
    for (final monster in _monsters) {
      if (monster.id == id) {
        if (!_canHearMonsterVoice(monster)) {
          unawaited(stopSpeaking());
        }
        return;
      }
    }
    unawaited(stopSpeaking());
  }

  void pauseBattle() {
    _isPaused = true;
    _buttonDirection = null;
    _heldKeys.clear();
    unawaited(stopSpeaking());
    _safeNotify();
  }

  void resumeBattle() {
    _isPaused = false;
    _safeNotify();
  }

  void _persistBattleOutcome(
    LoadedBattleMap map, {
    required bool isVictory,
  }) {
    if (_outcomeRecorded) return;
    _outcomeRecorded = true;
    unawaited(
      GameStateService.instance.recordBattleOutcome(
        mapId: map.config.id,
        mapName: map.config.displayName,
        topicId: effectiveTopicId,
        topicLabel: resolvedTopic.label,
        heroId: hero.id,
        isVictory: isVictory,
        monstersDefeated: defeatedCount,
        totalMonsters: _monsters.length,
        correctAnswers: _correctAnswers,
        wrongAnswers: _wrongAnswers,
        maxStreak: _bestRunStreak,
        coinsEarned: _coinsEarned,
        gemsEarned: _gemsEarned,
        expEarned: _expEarned,
        alreadyCountedInBattle: true,
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _resolveAnswerTimer?.cancel();
    _ttsService.onComplete = null;
    _ttsService.onError = null;
    _ttsService.dispose();
    AudioService.instance.resumeLobbyMusic();
    super.dispose();
  }
}
