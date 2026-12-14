import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:battlelingual/core/database/app_database.dart';
import 'package:battlelingual/core/models/player_data_models.dart';
import 'package:battlelingual/core/services/cloud_sync_service.dart';
import 'package:battlelingual/features/achievements/models/achievement_item.dart';
import 'package:battlelingual/features/gameplay/models/topic_run_progress.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:battlelingual/features/tutorial/controller/tutorial_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

class SignInOutcome {
  final bool success;
  final String? errorMessage;
  final DeviceConflictInfo? conflict;

  const SignInOutcome._({
    required this.success,
    this.errorMessage,
    this.conflict,
  });

  factory SignInOutcome.success() => const SignInOutcome._(success: true);

  factory SignInOutcome.failure(String message) =>
      SignInOutcome._(success: false, errorMessage: message);

  factory SignInOutcome.conflict(DeviceConflictInfo conflict) =>
      SignInOutcome._(success: false, conflict: conflict);
}

class ActionResult {
  final bool success;
  final String message;

  const ActionResult({required this.success, required this.message});
}

class SyncResult {
  final bool success;
  final String message;

  const SyncResult({required this.success, required this.message});
}

class VocabularySyncProgress {
  final double progress;
  final String status;
  final int downloadedTopics;
  final int downloadedWords;

  const VocabularySyncProgress({
    required this.progress,
    required this.status,
    required this.downloadedTopics,
    required this.downloadedWords,
  });
}

/// Central offline-first state coordinator backed by SQLite + Firebase Sync.
class GameStateService extends ChangeNotifier {
  static final GameStateService instance = GameStateService._();
  static const Uuid _uuid = Uuid();

  final AppDatabase _db = AppDatabase.instance;
  final CloudSyncService _cloud = CloudSyncService.instance;

  bool _initialized = false;
  bool _isBusy = false;
  bool _isOnline = false;
  String? _deviceId;
  String? _sessionToken;
  String? _activeConflictDeviceName;
  AuthAccountInfo? _pendingConflictAuth;

  PlayerProfile? _profile;
  List<HeroProgressRecord> _heroRecords = [];
  List<AchievementProgressRecord> _achievementRecords = [];
  List<BattleReportRecord> _battleReports = [];
  List<ActivityLogRecord> _activityLogs = [];
  List<VocabularyTopicRecord> _vocabTopics = [];
  List<VocabularyWordRecord> _vocabWords = [];
  TopicRunProgress? _savedTopicRun;

  Future<void> _syncQueue = Future<void>.value();
  Future<void> _dbQueue = Future<void>.value();
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<Map<String, dynamic>?>? _cloudWatchSub;
  StreamSubscription<List<Map<String, dynamic>>>? _topicsWatchSub;
  Timer? _heartbeatTimer;

  GameStateService._();

  bool get isInitialized => _initialized;
  bool get isBusy => _isBusy;
  bool get isOnline => _isOnline;
  bool get isSignedIn => _profile != null;
  String? get deviceId => _deviceId;
  String? get sessionToken => _sessionToken;
  String? get activeConflictDeviceName => _activeConflictDeviceName;

  PlayerProfile? get profile => _profile;
  List<HeroProgressRecord> get heroRecords => List.unmodifiable(_heroRecords);
  List<AchievementProgressRecord> get achievementRecords =>
      List.unmodifiable(_achievementRecords);
  List<BattleReportRecord> get battleReports =>
      List.unmodifiable(_battleReports);
  List<ActivityLogRecord> get activityLogs => List.unmodifiable(_activityLogs);

  String get username => _profile?.username ?? 'Adventurer';
  String get email => _profile?.email ?? '';
  int get coins => _profile?.coins ?? 0;
  int get gems => _profile?.gems ?? 0;
  int get exp => _profile?.exp ?? 0;
  int get maxExp => _profile?.maxExp ?? 300;
  int get level => _profile?.level ?? 1;
  String get equippedHeroId => _profile?.equippedHeroId ?? 'aldric';
  bool get onboardingClaimed => _profile?.onboardingClaimed ?? false;
  bool get tutorialCompleted => _profile?.tutorialCompleted ?? false;
  bool get autoSyncEnabled => _profile?.autoSyncEnabled ?? true;
  bool get termsAccepted => _profile?.termsAccepted ?? false;
  DateTime? get lastBackupAt => _profile?.lastBackupAt;
  DateTime? get lastRestoreAt => _profile?.lastRestoreAt;
  int get unreadNotificationCount =>
      _activityLogs.where((log) => !log.isRead).length;

  /// Returns decoded avatar bytes if stored in [PlayerProfile.avatarBase64].
  Uint8List? get avatarBytes {
    final b64 = _profile?.avatarBase64;
    if (b64 == null || b64.isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  /// True when the given hero is unlocked for play in SQLite.
  /// If unauthenticated (e.g., standalone widget tests), only Aldric is unlocked.
  bool isHeroUnlocked(String heroId) {
    if (_heroRecords.isEmpty) return heroId == 'aldric';
    for (final r in _heroRecords) {
      if (r.heroId == heroId) return r.isUnlocked;
    }
    return heroId == 'aldric';
  }

  int getHeroLevel(String heroId) {
    for (final r in _heroRecords) {
      if (r.heroId == heroId) return r.level.clamp(1, LobbyHero.maxLevel);
    }
    return 1;
  }

  /// Hydrated heroes list for Lobby & Upgrade screens.
  List<LobbyHero> get lobbyHeroes {
    return defaultLobbyHeroes.map((base) {
      final targetLevel = getHeroLevel(base.id);
      var hero = base;
      for (int i = 1; i < targetLevel; i++) {
        hero = hero.upgraded();
      }
      return hero;
    }).toList();
  }

  LobbyHero get equippedHero {
    final heroes = lobbyHeroes;
    for (final hero in heroes) {
      if (hero.id == equippedHeroId && isHeroUnlocked(hero.id)) {
        return hero;
      }
    }
    for (final hero in heroes) {
      if (isHeroUnlocked(hero.id)) return hero;
    }
    return heroes.first;
  }

  /// Hydrated heroes list for the Shop screen (Aldric owned, others locked until bought).
  List<HeroShopItem> get shopHeroes {
    return defaultHeroShopItems.map((item) {
      return item.copyWith(isOwned: isHeroUnlocked(item.id));
    }).toList();
  }

  /// Hydrated achievements list from SQLite (`0` progress initially).
  List<AchievementItem> get achievements {
    final map = {for (final a in _achievementRecords) a.achievementId: a};
    return defaultAchievements.map((base) {
      final record = map[base.id];
      if (record == null) {
        final initial =
            (base.id == 'hero_recruiter' || base.id == 'legend_roster') ? 1 : 0;
        return base.copyWith(currentProgress: initial, isClaimed: false);
      }
      return base.copyWith(
        currentProgress: record.currentProgress,
        isClaimed: record.isClaimed,
      );
    }).toList();
  }

  List<VocabularyTopicRecord> get vocabTopics => List.unmodifiable(_vocabTopics);

  /// Dynamic list of playable curriculum topics: the 7 starter Spanish categories
  /// (with any cloud metadata/image overrides applied) followed by any live custom
  /// topics published from the BattleLingual Admin Portal.
  List<LibraryTopic> get availableTopics {
    final byId = <String, LibraryTopic>{
      for (final category in LibraryCategory.values)
        category.name: LibraryTopic.fromLegacy(category),
    };
    final customTopics = <LibraryTopic>[];

    for (final rec in _vocabTopics) {
      if (rec.status != 'published') continue;
      final legacy = tryParseLibraryCategory(rec.id);
      final resolved = LibraryTopic.fromMetadata(
        id: rec.id,
        label: rec.label,
        spanishTitle: rec.spanishTitle,
        iconImage: rec.iconImage,
      );
      if (legacy != null) {
        byId[rec.id] = resolved;
      } else {
        byId[rec.id] = resolved;
        customTopics.add(resolved);
      }
    }

    customTopics.sort(
      (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return [
      for (final category in LibraryCategory.values) byId[category.name]!,
      ...customTopics,
    ];
  }

  /// Resolves metadata & icon image for any [topicId], falling back safely.
  LibraryTopic topicById(String topicId) {
    final cleanId = topicId.trim();
    for (final topic in availableTopics) {
      if (topic.id == cleanId) return topic;
    }
    for (final rec in _vocabTopics) {
      if (rec.id == cleanId) {
        return LibraryTopic.fromMetadata(
          id: rec.id,
          label: rec.label,
          spanishTitle: rec.spanishTitle,
          iconImage: rec.iconImage,
        );
      }
    }
    return LibraryTopic.fromMetadata(id: cleanId);
  }

  TopicRunProgress? get savedTopicRun => _savedTopicRun;

  bool hasSavedRunForTopic(LibraryCategory category) =>
      hasSavedRunForTopicId(category.name);

  bool hasSavedRunForTopicId(String topicId) {
    final run = _savedTopicRun;
    return run != null && run.topicId == topicId && run.hasProgress;
  }

  Future<void> saveTopicRunProgress(TopicRunProgress progress) async {
    _savedTopicRun = progress;
    if (_initialized) {
      try {
        await _db.setSessionValue(
          'active_topic_run',
          jsonEncode(progress.toJson()),
        );
      } catch (_) {
        // Ignore storage write errors in isolated test environments.
      }
    }
    notifyListeners();
  }

  Future<void> clearTopicRunProgress() async {
    _savedTopicRun = null;
    if (_initialized) {
      try {
        await _db.setSessionValue('active_topic_run', null);
      } catch (_) {
        // Ignore storage write errors in isolated test environments.
      }
    }
    notifyListeners();
  }

  /// Returns downloaded lessons stored on this phone (with starter offline words fallback).
  List<LibraryWordItem> get libraryWords {
    if (_vocabWords.isEmpty) {
      return List<LibraryWordItem>.from(defaultSpanishLibraryWords);
    }
    return _vocabWords.map(_toLibraryWordItem).toList();
  }

  /// Number of approved words currently ready for a given topic.
  int wordCountForCategory(LibraryCategory category) =>
      wordCountForTopic(category.name);

  int wordCountForTopic(String topicId) => wordsForTopic(topicId).length;

  /// Returns total, mastered, and due-for-review word counts for a topic.
  ({int total, int mastered, int due}) topicMasterySummary(
    LibraryCategory category,
  ) =>
      topicMasterySummaryForId(category.name);

  ({int total, int mastered, int due}) topicMasterySummaryForId(
    String topicId,
  ) {
    final matchingRecords = _vocabWords
        .where((w) => w.topicId == topicId && w.status == 'approved')
        .toList();
    if (matchingRecords.isEmpty) {
      final fallback = defaultSpanishLibraryWords
          .where((w) => w.effectiveTopicId == topicId)
          .toList();
      final mastered = fallback.where((w) => w.isMastered).length;
      return (total: fallback.length, mastered: mastered, due: 0);
    }
    final mastered = matchingRecords
        .where((w) => w.wrongCount == 0 && w.reviewStage > 0)
        .length;
    final due = matchingRecords.where((w) => w.isDueForReview).length;
    return (total: matchingRecords.length, mastered: mastered, due: due);
  }

  /// Persists the player's Library mastery toggle in SQLite.
  Future<void> setWordMastered(String wordId, bool isMastered) async {
    try {
      await _db.setWordMastered(wordId: wordId, isMastered: isMastered);
      await _reloadVocab();
      notifyListeners();
    } catch (_) {}
  }

  /// Returns words for a given topic, prioritizing missed words due for review.
  List<LibraryWordItem> wordsForCategory(LibraryCategory category) =>
      wordsForTopic(category.name);

  List<LibraryWordItem> wordsForTopic(String topicId) {
    final matchingRecords = _vocabWords
        .where((w) => w.topicId == topicId && w.status == 'approved')
        .toList();
    if (matchingRecords.isEmpty) {
      return defaultSpanishLibraryWords
          .where((w) => w.effectiveTopicId == topicId)
          .toList();
    }

    matchingRecords.sort((a, b) {
      final aDue = a.isDueForReview ? 0 : 1;
      final bDue = b.isDueForReview ? 0 : 1;
      if (aDue != bDue) return aDue.compareTo(bDue);
      return b.wrongCount.compareTo(a.wrongCount);
    });
    return matchingRecords.map(_toLibraryWordItem).toList();
  }

  LibraryWordItem _toLibraryWordItem(VocabularyWordRecord rec) {
    final cat = tryParseLibraryCategory(rec.topicId) ?? LibraryCategory.greetings;
    return LibraryWordItem(
      id: rec.id,
      category: cat,
      topicId: rec.topicId,
      spanish: rec.spanish,
      english: rec.english,
      phonetic: rec.phonetic,
      partOfSpeech: rec.partOfSpeech,
      exampleSpanish: rec.exampleSpanish,
      exampleEnglish: rec.exampleEnglish,
      isMastered: rec.wrongCount == 0 && rec.reviewStage > 0,
    );
  }

  Future<T> _enqueueSync<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _syncQueue = _syncQueue.then((_) async {
      try {
        final result = await action();
        if (!completer.isCompleted) completer.complete(result);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<T> _withDbLock<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _dbQueue = _dbQueue.then((_) async {
      try {
        final result = await action();
        if (!completer.isCompleted) completer.complete(result);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<void> resetForTesting() async {
    _stopCloudWatchers();
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    _initialized = false;
    _isBusy = false;
    _isOnline = false;
    _deviceId = null;
    _sessionToken = null;
    _activeConflictDeviceName = null;
    _pendingConflictAuth = null;
    _profile = null;
    _heroRecords = [];
    _achievementRecords = [];
    _battleReports = [];
    _activityLogs = [];
    _vocabTopics = [];
    _vocabWords = [];
    _savedTopicRun = null;
    _syncQueue = Future<void>.value();
    _dbQueue = Future<void>.value();
    TutorialController.instance.resetForTesting();
    notifyListeners();
  }

  /// Boots saved data on this phone cleanly (works offline) and attaches
  /// cloud sync + live lesson listeners when online.
  Future<void> initialize() async {
    if (_initialized) return;

    await _db.seedDefaultVocabularyIfEmpty();
    await _reloadVocab();

    _deviceId = await _db.getOrCreateDeviceId();
    final activeUid = await _db.getActiveUid();
    final fallbackAuth = _cloud.backend.currentAuthUser;
    final uid = activeUid ?? fallbackAuth?.uid;

    if (uid != null && uid.isNotEmpty) {
      await _db.ensureAccountInitialized(
        uid: uid,
        email: fallbackAuth?.email ?? '',
        displayName: fallbackAuth?.displayName ?? 'Adventurer',
        termsAccepted: true,
      );
      await _db.setActiveUid(uid);
      await _reloadUid(uid);
      _sessionToken = _profile?.activeSessionToken ?? _uuid.v4();
    }

    _isOnline = await _cloud.backend.hasInternetAccess();
    _startConnectivityWatcher();

    if (_profile != null) {
      _startCloudSessionWatchers();
      if (_isOnline && _profile!.autoSyncEnabled) {
        unawaited(_autoSyncOnStartup());
      }
    }
    _startPublishedTopicsWatcher();

    _initialized = true;
    notifyListeners();
  }

  Future<void> _autoSyncOnStartup() async {
    if (_profile == null || _deviceId == null) return;
    try {
      final conflict = await _cloud.checkSessionConflict(
        _profile!.uid,
        _deviceId!,
      );
      if (conflict != null) {
        _activeConflictDeviceName = conflict.otherDeviceName;
        _stopCloudWatchers();
        notifyListeners();
        return;
      }
      await _cloud.claimSessionLock(
        uid: _profile!.uid,
        deviceId: _deviceId!,
        sessionToken: _sessionToken ?? _uuid.v4(),
      );
      await backupNow(isAuto: true);
      await syncVocabularyFromCloud();
    } catch (_) {
      // Offline or transient cloud failure — local SQLite keeps running seamlessly.
    }
  }

  Future<void> _reloadUid(String uid) async {
    _profile = await _db.getProfile(uid);
    _heroRecords = await _db.getHeroes(uid);
    _achievementRecords = await _db.getAchievements(uid);
    _battleReports = await _db.getBattleReports(uid, limit: 100);
    _activityLogs = await _db.getActivityLogs(uid, limit: 120);
    _savedTopicRun = TopicRunProgress.tryDecode(
      await _db.getSessionValue('active_topic_run'),
    );
  }

  Future<void> _reloadVocab() async {
    _vocabTopics = await _db.getVocabularyTopics();
    _vocabWords = await _db.getVocabularyWords();
  }

  void _startPublishedTopicsWatcher() {
    _topicsWatchSub?.cancel();
    _topicsWatchSub = _cloud.backend.watchPublishedTopics().listen(
      (rawTopics) {
        if (rawTopics.isEmpty) return;
        unawaited(_ingestPublishedTopics(rawTopics));
      },
      onError: (_) {},
    );
  }

  Future<({int topics, int words})> _ingestPublishedTopics(
    List<Map<String, dynamic>> rawTopics,
  ) async {
    final result = await _upsertCloudTopicBatch(rawTopics);
    if (result.topics > 0 || result.statusChanged) {
      await _reloadVocab();
      notifyListeners();
    }
    return (topics: result.topics, words: result.words);
  }

  Future<({int topics, int words, bool statusChanged})> _upsertCloudTopicBatch(
    List<Map<String, dynamic>> rawTopics, {
    void Function(
      int index,
      int total,
      Map<String, dynamic> raw,
      int syncedTopics,
      int syncedWords,
    )? onStep,
  }) async {
    final localTopics = {
      for (final t in await _db.getVocabularyTopics()) t.id: t,
    };
    final total = rawTopics.isEmpty ? 1 : rawTopics.length;
    final incomingIds = <String>{};
    int updatedTopics = 0;
    int updatedWords = 0;

    for (int i = 0; i < rawTopics.length; i++) {
      final raw = rawTopics[i];
      final topicId = ((raw['id'] as String?) ?? '').trim();
      if (topicId.isEmpty) continue;
      incomingIds.add(topicId);

      final rawVersion = raw['version'];
      final cloudVersion = rawVersion is num ? rawVersion.toInt() : 1;
      final cloudLabel = ((raw['label'] as String?) ?? topicId).trim();
      final cloudSpanishTitle = ((raw['spanishTitle'] as String?) ?? '').trim();
      final cloudIconImage = ((raw['iconImage'] as String?) ?? '').trim();
      final localTopic = localTopics[topicId];
      final localVersion = localTopic?.version ?? 0;
      final rawWords = (raw['words'] as List?) ?? const [];

      onStep?.call(i, total, raw, updatedTopics, updatedWords);

      final parsedWords = _parseCloudWords(topicId, rawWords);
      final existingCount = _vocabWords
          .where((w) => w.topicId == topicId)
          .length;
      final metadataChanged = localTopic == null ||
          localTopic.label != cloudLabel ||
          localTopic.spanishTitle != cloudSpanishTitle ||
          localTopic.iconImage != cloudIconImage ||
          localTopic.status != 'published';
      final shouldUpsert = parsedWords.isNotEmpty
          ? (cloudVersion > localVersion ||
              metadataChanged ||
              parsedWords.length != existingCount)
          : (localTopic != null && metadataChanged);

      if (shouldUpsert) {
        await _db.upsertTopicFromCloud(
          VocabularyTopicRecord(
            id: topicId,
            language: (raw['language'] as String?) ?? 'es',
            label: cloudLabel.isNotEmpty ? cloudLabel : topicId,
            spanishTitle: cloudSpanishTitle,
            iconImage: cloudIconImage,
            version: cloudVersion,
            status: 'published',
            updatedAt: DateTime.now().toUtc(),
          ),
          parsedWords,
        );
        updatedTopics++;
        updatedWords += parsedWords.length;
      }
    }

    bool statusChanged = false;
    if (incomingIds.isNotEmpty) {
      final unpublishedCustomIds = localTopics.values
          .where(
            (t) =>
                tryParseLibraryCategory(t.id) == null &&
                t.status == 'published' &&
                !incomingIds.contains(t.id),
          )
          .map((t) => t.id)
          .toList();
      if (unpublishedCustomIds.isNotEmpty) {
        await _db.markTopicsStatus(unpublishedCustomIds, 'draft');
        statusChanged = true;
      }
    }

    return (
      topics: updatedTopics,
      words: updatedWords,
      statusChanged: statusChanged,
    );
  }

  List<VocabularyWordRecord> _parseCloudWords(
    String topicId,
    List<dynamic> rawWords,
  ) {
    final parsed = <VocabularyWordRecord>[];
    for (final item in rawWords) {
      if (item is! Map) continue;
      final m = item.cast<String, dynamic>();
      if ((m['status'] as String?) != 'approved') continue;
      parsed.add(
        VocabularyWordRecord(
          id: (m['id'] as String?) ?? '${topicId}_${parsed.length + 1}',
          topicId: topicId,
          spanish: (m['spanish'] as String?) ?? '',
          english: (m['english'] as String?) ?? '',
          phonetic: (m['phonetic'] as String?) ?? '',
          partOfSpeech: (m['partOfSpeech'] as String?) ?? 'Word',
          exampleSpanish: (m['exampleSpanish'] as String?) ?? '',
          exampleEnglish: (m['exampleEnglish'] as String?) ?? '',
          deeplVerified: (m['deeplVerified'] as bool?) ?? false,
          status: 'approved',
        ),
      );
    }
    return parsed;
  }

  void _startConnectivityWatcher() {
    _connectivitySub?.cancel();
    _connectivitySub = _cloud.backend.onConnectivityChanged.listen((online) {
      final changed = _isOnline != online;
      _isOnline = online;
      if (changed) notifyListeners();
      if (online) {
        unawaited(syncVocabularyFromCloud());
      }
      if (online &&
          _profile != null &&
          _profile!.autoSyncEnabled &&
          _activeConflictDeviceName == null) {
        unawaited(backupNow(isAuto: true));
      }
    });
  }

  void _startCloudSessionWatchers() {
    _stopCloudWatchers();
    final profile = _profile;
    final myDeviceId = _deviceId;
    if (profile == null || myDeviceId == null) return;

    _cloudWatchSub = _cloud.backend.watchUserDoc(profile.uid).listen((doc) {
      if (doc == null) return;
      final cloudDeviceId = doc['activeDeviceId'] as String?;
      final cloudToken = doc['activeSessionToken'] as String?;
      final cloudHeartbeat = DateTime.tryParse(
        (doc['sessionHeartbeatAt'] as String?) ?? '',
      )?.toUtc();
      if (cloudDeviceId != null &&
          cloudDeviceId.isNotEmpty &&
          cloudDeviceId != myDeviceId &&
          cloudHeartbeat != null &&
          DateTime.now().toUtc().difference(cloudHeartbeat) <=
              CloudSyncService.activeSessionWindow) {
        _activeConflictDeviceName =
            (doc['activeDeviceName'] as String?) ?? 'Another device';
        _heartbeatTimer?.cancel();
        _heartbeatTimer = null;
        unawaited(_cloudWatchSub?.cancel());
        _cloudWatchSub = null;
        _db.insertActivityLog(
          ActivityLogRecord(
            uid: profile.uid,
            eventType: 'security',
            title: 'Concurrent Session Detected',
            details:
                '${_activeConflictDeviceName!} signed into this account. Local play paused to protect progress.',
            deviceId: myDeviceId,
            status: 'warning',
            createdAt: DateTime.now().toUtc(),
          ),
        ).then((_) => _reloadUid(profile.uid)).then((_) => notifyListeners());
        notifyListeners();
      } else if (cloudDeviceId == myDeviceId &&
          cloudToken != null &&
          _sessionToken != null &&
          cloudToken != _sessionToken) {
        // Same device ID with newer token shouldn't normally occur, keep aligned.
        _sessionToken = cloudToken;
      }
    });

    _heartbeatTimer = Timer.periodic(const Duration(seconds: 45), (_) async {
      if (!_isOnline ||
          _profile == null ||
          _deviceId == null ||
          _sessionToken == null ||
          _activeConflictDeviceName != null) {
        return;
      }
      try {
        await _cloud.sendHeartbeat(
          uid: _profile!.uid,
          deviceId: _deviceId!,
          sessionToken: _sessionToken!,
        );
      } catch (_) {}
    });
  }

  void _stopCloudWatchers() {
    _cloudWatchSub?.cancel();
    _cloudWatchSub = null;
    _topicsWatchSub?.cancel();
    _topicsWatchSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// Google + Firebase authentication with mandatory Terms acceptance and
  /// 2-device concurrent play check.
  Future<SignInOutcome> signInWithGoogle({
    required bool termsAccepted,
    bool forceTakeOver = false,
  }) async {
    if (!termsAccepted) {
      return SignInOutcome.failure(
        'Please accept the Terms of Service & Privacy Policy to continue.',
      );
    }

    _isBusy = true;
    notifyListeners();

    try {
      if (!_initialized) {
        _deviceId = await _db.getOrCreateDeviceId();
        _initialized = true;
      }
      _deviceId ??= await _db.getOrCreateDeviceId();

      final auth = (_pendingConflictAuth != null && forceTakeOver)
          ? _pendingConflictAuth!
          : await _cloud.backend.signInWithGoogle();

      _isOnline = await _cloud.backend.hasInternetAccess();

      // Check 2-device active lock unless taking over.
      if (!forceTakeOver) {
        try {
          final conflict = await _cloud.checkSessionConflict(
            auth.uid,
            _deviceId!,
          );
          if (conflict != null) {
            _pendingConflictAuth = auth;
            return SignInOutcome.conflict(conflict);
          }
        } catch (_) {
          // Allow sign-in completion if Firestore read briefly fails.
        }
      }

      _pendingConflictAuth = null;
      return await _completeAuthenticatedSession(auth);
    } on CloudSignInFailure catch (e) {
      return SignInOutcome.failure(e.message);
    } catch (_) {
      return SignInOutcome.failure(
        'Unable to sign in right now. Please check your internet connection and try again.',
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Resolves a pending sign-in conflict by taking over the session lock.
  Future<SignInOutcome> resolvePendingSignInTakeOver() async {
    return signInWithGoogle(termsAccepted: true, forceTakeOver: true);
  }

  void clearPendingSignInConflict() {
    _pendingConflictAuth = null;
  }

  Future<SignInOutcome> _completeAuthenticatedSession(
    AuthAccountInfo auth,
  ) async {
    final now = DateTime.now().toUtc();
    _sessionToken = _uuid.v4();
    _activeConflictDeviceName = null;

    await _db.ensureAccountInitialized(
      uid: auth.uid,
      email: auth.email,
      displayName: auth.displayName,
      termsAccepted: true,
      termsAcceptedAt: now,
    );

    final localSnapshot = await _db.exportSnapshot(auth.uid);
    Map<String, dynamic>? cloudDoc;
    try {
      cloudDoc = await _cloud.backend.fetchUserDoc(auth.uid);
    } catch (_) {
      cloudDoc = null;
    }

    if (localSnapshot != null && cloudDoc != null) {
      final cloudSnapshot = _cloud.cloudMapToSnapshot(
        cloudDoc,
        localFallback: localSnapshot,
      );
      if (cloudSnapshot != null) {
        final merged = _cloud.mergeSnapshots(
          local: localSnapshot,
          cloud: cloudSnapshot,
        );
        final withLock = AccountSnapshot(
          profile: merged.profile.copyWith(
            activeDeviceId: _deviceId,
            activeSessionToken: _sessionToken,
            lastRestoreAt: now,
          ),
          heroes: merged.heroes,
          achievements: merged.achievements,
          battleReports: merged.battleReports,
        );
        await _db.restoreSnapshot(withLock);
        await _db.insertActivityLog(
          ActivityLogRecord(
            uid: auth.uid,
            eventType: 'restore',
            title: 'Cloud Account Synced',
            details:
                'Synced cloud progress on ${_cloud.currentDeviceName} (${withLock.profile.coins} coins, ${withLock.profile.gems} gems).',
            deviceId: _deviceId,
            status: 'success',
            createdAt: now,
          ),
        );
      }
    }

    // Record device transfer if signing in on a different phone than last active.
    final prevCloudDevice = cloudDoc?['activeDeviceId'] as String?;
    final prevCloudDeviceName = cloudDoc?['activeDeviceName'] as String?;
    if (prevCloudDevice != null &&
        prevCloudDevice.isNotEmpty &&
        prevCloudDevice != _deviceId) {
      await _db.insertActivityLog(
        ActivityLogRecord(
          uid: auth.uid,
          eventType: 'device_transfer',
          title: 'Transferred to This Device',
          details:
              'Moved active play from ${prevCloudDeviceName ?? "previous device"} to ${_cloud.currentDeviceName}.',
          deviceId: _deviceId,
          status: 'warning',
          createdAt: now,
        ),
      );
    }

    // Write session lock & initial snapshot to cloud backup.
    try {
      final freshSnapshot = await _db.exportSnapshot(auth.uid);
      if (freshSnapshot != null) {
        final withSession = freshSnapshot.profile.copyWith(
          activeDeviceId: _deviceId,
          activeSessionToken: _sessionToken,
          lastBackupAt: now,
        );
        await _db.saveProfile(withSession);
        await _cloud.backend.writeUserDoc(
          auth.uid,
          _cloud.snapshotToCloudMap(
            AccountSnapshot(
              profile: withSession,
              heroes: freshSnapshot.heroes,
              achievements: freshSnapshot.achievements,
              battleReports: freshSnapshot.battleReports,
              recentLogs: freshSnapshot.recentLogs,
            ),
            deviceId: _deviceId!,
            sessionToken: _sessionToken!,
          ),
          merge: true,
        );
      }
    } catch (_) {
      // Offline or cloud write delayed — progress remains saved on phone.
    }

    await _db.setActiveUid(auth.uid);
    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: auth.uid,
        eventType: 'auth',
        title: 'Signed In',
        details:
            'Signed in with Google on ${_cloud.currentDeviceName}. Terms & Privacy accepted.',
        deviceId: _deviceId,
        status: 'success',
        createdAt: DateTime.now().toUtc(),
      ),
    );

    await _reloadUid(auth.uid);
    _startCloudSessionWatchers();
    _startPublishedTopicsWatcher();
    return SignInOutcome.success();
  }

  /// Takes back session control after another device opened this account.
  Future<void> takeOverActiveSession() async {
    if (_profile == null || _deviceId == null) return;
    final prevDevice = _activeConflictDeviceName ?? 'another device';
    _activeConflictDeviceName = null;
    _sessionToken = _uuid.v4();
    await _db.saveProfile(
      _profile!.copyWith(
        activeDeviceId: _deviceId,
        activeSessionToken: _sessionToken,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: _profile!.uid,
        eventType: 'device_transfer',
        title: 'Resumed Play on This Device',
        details:
            'Transferred active play back from $prevDevice to ${_cloud.currentDeviceName}.',
        deviceId: _deviceId,
        status: 'warning',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    try {
      await _cloud.claimSessionLock(
        uid: _profile!.uid,
        deviceId: _deviceId!,
        sessionToken: _sessionToken!,
      );
      await restoreNow();
    } catch (_) {}
    await _reloadUid(_profile!.uid);
    _startCloudSessionWatchers();
    notifyListeners();
  }

  /// First-enter Lobby onboarding: sets player name and awards 500 coins & 100 gems.
  /// Only Aldric remains unlocked.
  Future<String?> claimOnboardingGift(String rawPlayerName) async {
    final validationError = AppDatabase.validateUsername(rawPlayerName);
    if (validationError != null) return validationError;

    final claimedNow = await _withDbLock<bool>(() async {
      var profile = _profile;
      if (profile != null) {
        profile = await _db.getProfile(profile.uid) ?? profile;
      } else {
        // Graceful fallback for standalone unit/widget usage without SignIn.
        _deviceId ??= await _db.getOrCreateDeviceId();
        profile = await _db.ensureAccountInitialized(
          uid: 'local_player',
          email: '',
          displayName: rawPlayerName.trim(),
          termsAccepted: true,
        );
        await _db.setActiveUid(profile.uid);
      }

      if (profile.onboardingClaimed) {
        return false;
      }

      final cleanName = rawPlayerName.trim();
      final now = DateTime.now().toUtc();
      final updated = profile.copyWith(
        username: cleanName,
        coins: profile.coins + 500,
        gems: profile.gems + 100,
        onboardingClaimed: true,
        equippedHeroId: 'aldric',
        pendingCoinsDelta: profile.pendingCoinsDelta + 500,
        pendingGemsDelta: profile.pendingGemsDelta + 100,
        updatedAt: now,
      );

      await _db.saveProfile(updated);
      await _db.insertActivityLog(
        ActivityLogRecord(
          uid: updated.uid,
          eventType: 'reward',
          title: 'Starter Gift Claimed',
          details:
              '$cleanName joined BattleLingual and claimed 500 Coins, 100 Gems, and Hero Aldric.',
          deviceId: _deviceId,
          status: 'success',
          createdAt: now,
        ),
      );

      await _reloadUid(updated.uid);
      return true;
    });

    if (!claimedNow) return null;
    notifyListeners();
    unawaited(_autoSyncIfEligible());
    return null;
  }

  /// Updates username, avatar photo, and/or auto-sync preference in SQLite.
  Future<String?> updateProfile({
    String? username,
    String? avatarPath,
    String? avatarBase64,
    bool clearAvatar = false,
    bool? autoSyncEnabled,
  }) async {
    final profile = _profile;
    if (profile == null) return 'No active profile loaded.';

    String nextName = profile.username;
    if (username != null) {
      final err = AppDatabase.validateUsername(username);
      if (err != null) return err;
      nextName = username.trim();
    }

    String? resolvedBase64 = avatarBase64;
    if (resolvedBase64 == null &&
        avatarPath != null &&
        avatarPath.isNotEmpty &&
        !clearAvatar) {
      try {
        final file = File(avatarPath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          if (bytes.lengthInBytes <= 350 * 1024) {
            resolvedBase64 = base64Encode(bytes);
          }
        }
      } catch (_) {}
    }

    final now = DateTime.now().toUtc();
    final updated = profile.copyWith(
      username: nextName,
      avatarPath: avatarPath,
      clearAvatarPath: clearAvatar,
      avatarBase64: resolvedBase64,
      clearAvatarBase64: clearAvatar,
      autoSyncEnabled: autoSyncEnabled ?? profile.autoSyncEnabled,
      updatedAt: now,
    );

    await _db.saveProfile(updated);
    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: profile.uid,
        eventType: 'profile',
        title: 'Profile Updated',
        details: 'Updated settings for $nextName (Auto-Sync: ${updated.autoSyncEnabled ? "On" : "Off"}).',
        deviceId: _deviceId,
        status: 'success',
        createdAt: now,
      ),
    );

    await _reloadUid(profile.uid);
    notifyListeners();
    unawaited(_autoSyncIfEligible());
    return null;
  }

  /// Unlocks a hero in the Shop using earned Gems and updates roster achievements.
  Future<ActionResult> unlockHero(String heroId) async {
    final res = await _withDbLock<ActionResult>(() async {
      final profile = _profile;
      if (profile == null) {
        return const ActionResult(
          success: false,
          message: 'Please sign in to unlock heroes.',
        );
      }

      HeroShopItem? item;
      for (final h in defaultHeroShopItems) {
        if (h.id == heroId) {
          item = h;
          break;
        }
      }
      if (item == null) {
        return const ActionResult(success: false, message: 'Hero not found.');
      }

      if (isHeroUnlocked(heroId)) {
        return ActionResult(
          success: false,
          message: '${item.name} is already unlocked.',
        );
      }

      if (profile.gems < item.price) {
        return ActionResult(
          success: false,
          message:
              'Not enough gems to unlock ${item.name} (Need ${item.price} gems).',
        );
      }

      final now = DateTime.now().toUtc();
      final updatedProfile = profile.copyWith(
        gems: profile.gems - item.price,
        pendingGemsDelta: profile.pendingGemsDelta - item.price,
        equippedHeroId: heroId,
        updatedAt: now,
      );
      await _db.saveProfile(updatedProfile);
      await _db.saveHero(
        HeroProgressRecord(
          uid: profile.uid,
          heroId: heroId,
          isUnlocked: true,
          level: 1,
          updatedAt: now,
        ),
      );

      final reloadedHeroes = await _db.getHeroes(profile.uid);
      final unlockedCount = reloadedHeroes.where((h) => h.isUnlocked).length;
      await _setAchievementProgress(profile.uid, 'hero_recruiter', unlockedCount);
      await _setAchievementProgress(profile.uid, 'legend_roster', unlockedCount);

      await _db.insertActivityLog(
        ActivityLogRecord(
          uid: profile.uid,
          eventType: 'shop',
          title: 'Hero Unlocked: ${item.name}',
          details: 'Purchased ${item.name} for ${item.price} gems.',
          deviceId: _deviceId,
          status: 'success',
          createdAt: now,
        ),
      );

      await _reloadUid(profile.uid);
      return ActionResult(
        success: true,
        message: '${item.name} joined your roster!',
      );
    });
    if (res.success) {
      notifyListeners();
      unawaited(_autoSyncIfEligible(forceOnlineCheck: true));
    }
    return res;
  }

  Future<bool> equipHero(String heroId) async {
    final profile = _profile;
    if (profile == null) return false;
    if (!isHeroUnlocked(heroId)) return false;
    if (profile.equippedHeroId == heroId) return true;

    final updated = profile.copyWith(
      equippedHeroId: heroId,
      updatedAt: DateTime.now().toUtc(),
    );
    await _db.saveProfile(updated);
    await _reloadUid(profile.uid);
    notifyListeners();
    unawaited(_autoSyncIfEligible());
    return true;
  }

  Future<ActionResult> upgradeHero(String heroId) async {
    final res = await _withDbLock<ActionResult>(() async {
      final profile = _profile;
      if (profile == null) {
        return const ActionResult(
          success: false,
          message: 'Please sign in to upgrade heroes.',
        );
      }
      if (!isHeroUnlocked(heroId)) {
        return const ActionResult(
          success: false,
          message: 'Unlock this hero in the Shop before upgrading.',
        );
      }

      final currentHero = lobbyHeroes.firstWhere(
        (h) => h.id == heroId,
        orElse: () => lobbyHeroes.first,
      );
      if (currentHero.isMaxLevel) {
        return ActionResult(
          success: false,
          message: '${currentHero.name} is already at max level!',
        );
      }

      final cost = currentHero.upgradeCost;
      if (profile.coins < cost) {
        return ActionResult(
          success: false,
          message: 'Not enough coins to upgrade ${currentHero.name}.',
        );
      }

      final now = DateTime.now().toUtc();
      final newLevel = currentHero.level + 1;
      await _db.saveProfile(
        profile.copyWith(
          coins: profile.coins - cost,
          pendingCoinsDelta: profile.pendingCoinsDelta - cost,
          updatedAt: now,
        ),
      );
      await _db.saveHero(
        HeroProgressRecord(
          uid: profile.uid,
          heroId: heroId,
          isUnlocked: true,
          level: newLevel,
          updatedAt: now,
        ),
      );
      await _db.insertActivityLog(
        ActivityLogRecord(
          uid: profile.uid,
          eventType: 'upgrade',
          title: 'Hero Upgraded: ${currentHero.name}',
          details: 'Upgraded to Lv. $newLevel for $cost coins.',
          deviceId: _deviceId,
          status: 'success',
          createdAt: now,
        ),
      );

      await _reloadUid(profile.uid);
      return ActionResult(
        success: true,
        message: '${currentHero.name} upgraded to Lv. $newLevel!',
      );
    });
    if (res.success) {
      notifyListeners();
      unawaited(_autoSyncIfEligible(forceOnlineCheck: true));
    }
    return res;
  }

  Future<ActionResult> claimAchievement(String achievementId) async {
    final res = await _withDbLock<ActionResult>(() async {
      final profile = _profile;
      if (profile == null) {
        return const ActionResult(
          success: false,
          message: 'Please sign in to claim achievements.',
        );
      }

      AchievementItem? item;
      for (final a in achievements) {
        if (a.id == achievementId) {
          item = a;
          break;
        }
      }
      if (item == null) {
        return const ActionResult(
          success: false,
          message: 'Achievement not found.',
        );
      }
      if (item.isClaimed) {
        return ActionResult(
          success: false,
          message: '${item.title} has already been claimed.',
        );
      }
      if (!item.isCompleted) {
        return const ActionResult(
          success: false,
          message: 'Complete this achievement before claiming its reward.',
        );
      }

      final now = DateTime.now().toUtc();
      final isCoins = item.rewardType == AchievementRewardType.coins;
      final updatedProfile = profile.copyWith(
        coins: isCoins ? profile.coins + item.rewardAmount : profile.coins,
        gems: !isCoins ? profile.gems + item.rewardAmount : profile.gems,
        pendingCoinsDelta: isCoins
            ? profile.pendingCoinsDelta + item.rewardAmount
            : profile.pendingCoinsDelta,
        pendingGemsDelta: !isCoins
            ? profile.pendingGemsDelta + item.rewardAmount
            : profile.pendingGemsDelta,
        updatedAt: now,
      );
      await _db.saveProfile(updatedProfile);
      await _db.saveAchievement(
        AchievementProgressRecord(
          uid: profile.uid,
          achievementId: achievementId,
          currentProgress: item.currentProgress,
          isClaimed: true,
          updatedAt: now,
        ),
      );
      await _db.insertActivityLog(
        ActivityLogRecord(
          uid: profile.uid,
          eventType: 'achievement',
          title: 'Achievement Claimed: ${item.title}',
          details:
              'Claimed +${item.rewardAmount} ${isCoins ? "Coins" : "Gems"}.',
          deviceId: _deviceId,
          status: 'success',
          createdAt: now,
        ),
      );

      await _reloadUid(profile.uid);
      return ActionResult(
        success: true,
        message:
            'Claimed +${item.rewardAmount} ${isCoins ? "Coins" : "Gems"} for ${item.title}!',
      );
    });
    if (res.success) {
      notifyListeners();
      unawaited(_autoSyncIfEligible(forceOnlineCheck: true));
    }
    return res;
  }

  /// Claims all currently completed, unclaimed achievements in one atomic update.
  Future<ActionResult> claimAllAchievements() async {
    final profile = _profile;
    if (profile == null) {
      return const ActionResult(
        success: false,
        message: 'Please sign in to claim achievements.',
      );
    }

    final claimable = achievements.where((a) => a.canClaim).toList();
    if (claimable.isEmpty) {
      return const ActionResult(
        success: false,
        message: 'No completed achievements ready to claim.',
      );
    }

    int addedCoins = 0;
    int addedGems = 0;
    final now = DateTime.now().toUtc();
    for (final item in claimable) {
      if (item.rewardType == AchievementRewardType.coins) {
        addedCoins += item.rewardAmount;
      } else {
        addedGems += item.rewardAmount;
      }
      await _db.saveAchievement(
        AchievementProgressRecord(
          uid: profile.uid,
          achievementId: item.id,
          currentProgress: item.currentProgress,
          isClaimed: true,
          updatedAt: now,
        ),
      );
    }

    await _db.saveProfile(
      profile.copyWith(
        coins: profile.coins + addedCoins,
        gems: profile.gems + addedGems,
        pendingCoinsDelta: profile.pendingCoinsDelta + addedCoins,
        pendingGemsDelta: profile.pendingGemsDelta + addedGems,
        updatedAt: now,
      ),
    );
    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: profile.uid,
        eventType: 'achievement',
        title: 'Claimed ${claimable.length} Achievements',
        details: 'Awarded +$addedCoins coins and +$addedGems gems.',
        deviceId: _deviceId,
        status: 'success',
        createdAt: now,
      ),
    );

    await _reloadUid(profile.uid);
    notifyListeners();
    unawaited(_autoSyncIfEligible(forceOnlineCheck: true));
    final parts = <String>[];
    if (addedCoins > 0) parts.add('+$addedCoins coins');
    if (addedGems > 0) parts.add('+$addedGems gems');
    return ActionResult(
      success: true,
      message: 'Claimed ${parts.join(' and ')}!',
    );
  }

  Future<void> markTutorialCompleted() async {
    final uid = _profile?.uid;
    if (uid == null) return;
    final updated = await _withDbLock<bool>(() async {
      final fresh = await _db.getProfile(uid);
      if (fresh == null || fresh.tutorialCompleted) return false;
      await _db.saveProfile(
        fresh.copyWith(
          tutorialCompleted: true,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      await _reloadUid(uid);
      return true;
    });
    if (!updated) return;
    notifyListeners();
    unawaited(_autoSyncIfEligible());
  }

  /// Records a single answer mid-battle so spaced review & achievement %
  /// update in real time without waiting for the end of the stage.
  Future<void> recordInBattleAnswer({
    required LibraryWordItem word,
    required bool isCorrect,
    int currentStreak = 0,
    bool defeatedMonster = false,
  }) async {
    if (!_initialized) return;
    try {
      await _db.recordWordReview(wordId: word.id, isCorrect: isCorrect);
      await _reloadVocab();

      final profile = _profile;
      if (profile == null) {
        notifyListeners();
        return;
      }

      final now = DateTime.now().toUtc();
      final nextWords = profile.totalCorrectWords + (isCorrect ? 1 : 0);
      final nextMonsters =
          profile.totalMonstersDefeated + (defeatedMonster ? 1 : 0);
      final nextBestStreak =
          currentStreak > profile.bestStreak ? currentStreak : profile.bestStreak;

      await _db.saveProfile(
        profile.copyWith(
          totalCorrectWords: nextWords,
          totalMonstersDefeated: nextMonsters,
          bestStreak: nextBestStreak,
          updatedAt: now,
        ),
      );

      await _setAchievementProgress(profile.uid, 'arena_champion', nextMonsters);
      await _setAchievementProgress(profile.uid, 'word_apprentice', nextWords);
      await _setAchievementProgress(profile.uid, 'fluent_scholar', nextWords);
      await _setAchievementProgress(
        profile.uid,
        'combo_linguist',
        nextBestStreak,
      );

      await _reloadUid(profile.uid);
      notifyListeners();
    } catch (_) {
      // Ignore storage access when invoked from isolated widget tests without DB init.
    }
  }

  /// Records a completed battle (victory or defeat) on the phone and updates achievements.
  Future<void> recordBattleOutcome({
    required String mapId,
    required String mapName,
    required String topicId,
    required String topicLabel,
    required String heroId,
    required bool isVictory,
    required int monstersDefeated,
    required int totalMonsters,
    required int correctAnswers,
    required int wrongAnswers,
    required int maxStreak,
    required int coinsEarned,
    required int gemsEarned,
    required int expEarned,
    bool alreadyCountedInBattle = false,
  }) async {
    final profile = _profile;
    if (profile == null) return;

    final now = DateTime.now().toUtc();
    int nextLevel = profile.level;
    int nextExp = profile.exp + expEarned;
    while (nextExp >= 300 + (nextLevel - 1) * 200) {
      nextExp -= 300 + (nextLevel - 1) * 200;
      nextLevel++;
    }

    final nextWins = profile.battlesWon + (isVictory ? 1 : 0);
    final nextMonsters = alreadyCountedInBattle
        ? profile.totalMonstersDefeated
        : profile.totalMonstersDefeated + monstersDefeated;
    final nextWords = alreadyCountedInBattle
        ? profile.totalCorrectWords
        : profile.totalCorrectWords + correctAnswers;
    final nextBestStreak =
        maxStreak > profile.bestStreak ? maxStreak : profile.bestStreak;

    final updated = profile.copyWith(
      coins: profile.coins + coinsEarned,
      gems: profile.gems + gemsEarned,
      exp: nextExp,
      level: nextLevel,
      battlesWon: nextWins,
      totalMonstersDefeated: nextMonsters,
      totalCorrectWords: nextWords,
      bestStreak: nextBestStreak,
      pendingCoinsDelta: profile.pendingCoinsDelta + coinsEarned,
      pendingGemsDelta: profile.pendingGemsDelta + gemsEarned,
      pendingExpDelta: profile.pendingExpDelta + expEarned,
      updatedAt: now,
    );
    await _db.saveProfile(updated);

    await _db.insertBattleReport(
      BattleReportRecord(
        uid: profile.uid,
        mapId: mapId,
        mapName: mapName,
        topicId: topicId,
        topicLabel: topicLabel,
        heroId: heroId,
        isVictory: isVictory,
        monstersDefeated: monstersDefeated,
        totalMonsters: totalMonsters,
        correctAnswers: correctAnswers,
        wrongAnswers: wrongAnswers,
        coinsEarned: coinsEarned,
        gemsEarned: gemsEarned,
        expEarned: expEarned,
        createdAt: now,
      ),
    );

    // Update achievement progress cleanly in SQLite.
    await _setAchievementProgress(profile.uid, 'first_blood', nextWins);
    await _setAchievementProgress(profile.uid, 'arena_champion', nextMonsters);
    await _setAchievementProgress(profile.uid, 'word_apprentice', nextWords);
    await _setAchievementProgress(profile.uid, 'fluent_scholar', nextWords);
    await _setAchievementProgress(
      profile.uid,
      'combo_linguist',
      nextBestStreak,
    );
    if (isVictory) {
      await _incrementAchievementProgress(profile.uid, 'unbroken_shield', 1);
    } else {
      await _resetUnclaimedAchievementProgress(profile.uid, 'unbroken_shield');
    }

    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: profile.uid,
        eventType: 'battle',
        title: isVictory ? 'Victory in $mapName' : 'Defeat in $mapName',
        details:
            '$topicLabel • $monstersDefeated/$totalMonsters monsters • +$coinsEarned coins, +$gemsEarned gems',
        deviceId: _deviceId,
        status: isVictory ? 'success' : 'warning',
        createdAt: now,
      ),
    );

    await _reloadUid(profile.uid);
    notifyListeners();
    unawaited(_autoSyncIfEligible());
  }

  Future<void> _setAchievementProgress(
    String uid,
    String achievementId,
    int value,
  ) async {
    final existing = await _db.getAchievements(uid);
    final now = DateTime.now().toUtc();
    for (final record in existing) {
      if (record.achievementId == achievementId) {
        if (value <= record.currentProgress) return;
        await _db.saveAchievement(
          record.copyWith(currentProgress: value, updatedAt: now),
        );
        return;
      }
    }
    await _db.saveAchievement(
      AchievementProgressRecord(
        uid: uid,
        achievementId: achievementId,
        currentProgress: value,
        isClaimed: false,
        updatedAt: now,
      ),
    );
  }

  Future<void> _incrementAchievementProgress(
    String uid,
    String achievementId,
    int delta,
  ) async {
    final existing = await _db.getAchievements(uid);
    final now = DateTime.now().toUtc();
    for (final record in existing) {
      if (record.achievementId == achievementId) {
        await _db.saveAchievement(
          record.copyWith(
            currentProgress: record.currentProgress + delta,
            updatedAt: now,
          ),
        );
        return;
      }
    }
    await _db.saveAchievement(
      AchievementProgressRecord(
        uid: uid,
        achievementId: achievementId,
        currentProgress: delta,
        isClaimed: false,
        updatedAt: now,
      ),
    );
  }

  Future<void> _resetUnclaimedAchievementProgress(
    String uid,
    String achievementId,
  ) async {
    final existing = await _db.getAchievements(uid);
    final now = DateTime.now().toUtc();
    for (final record in existing) {
      // Only reset an in-progress streak; keep completed achievements claimable.
      if (record.achievementId == achievementId &&
          !record.isClaimed &&
          record.currentProgress < 10) {
        await _db.saveAchievement(
          record.copyWith(currentProgress: 0, updatedAt: now),
        );
        return;
      }
    }
  }

  // ---- Battle Reports Query & Delete (Data Management CRUD) ----

  Future<List<BattleReportRecord>> queryBattleReports({
    String? searchQuery,
    bool? victoryFilter,
  }) async {
    final profile = _profile;
    if (profile == null) return const [];
    return _db.getBattleReports(
      profile.uid,
      searchQuery: searchQuery,
      victoryFilter: victoryFilter,
    );
  }

  Future<void> deleteBattleReport(int reportId) async {
    final profile = _profile;
    if (profile == null) return;
    await _db.deleteBattleReport(profile.uid, reportId);
    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: profile.uid,
        eventType: 'report',
        title: 'Battle Report Deleted',
        details: 'Removed battle log #$reportId from your saved history.',
        deviceId: _deviceId,
        status: 'success',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    await _reloadUid(profile.uid);
    notifyListeners();
    unawaited(_autoSyncIfEligible());
  }

  Future<void> clearBattleReports() async {
    final profile = _profile;
    if (profile == null) return;
    await _db.clearBattleReports(profile.uid);
    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: profile.uid,
        eventType: 'report',
        title: 'Battle Reports Cleared',
        details: 'Cleared local battle history records.',
        deviceId: _deviceId,
        status: 'warning',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    await _reloadUid(profile.uid);
    notifyListeners();
    unawaited(_autoSyncIfEligible());
  }

  // ---- Backup, Restore & Cloud Lessons Sync ----

  Future<void> _autoSyncIfEligible({bool forceOnlineCheck = false}) async {
    if (_profile == null ||
        !_profile!.autoSyncEnabled ||
        _activeConflictDeviceName != null) {
      return;
    }
    if (forceOnlineCheck) {
      _isOnline = await _cloud.backend.hasInternetAccess();
    }
    if (!_isOnline) return;
    await backupNow(isAuto: true);
  }

  /// Downloads any newer published topics/words from cloud lessons to this phone.
  Future<VocabularySyncProgress> syncVocabularyFromCloud({
    ValueChanged<VocabularySyncProgress>? onProgress,
  }) {
    return _enqueueSync<VocabularySyncProgress>(() async {
      void emit(double p, String msg, int tCount, int wCount) {
        onProgress?.call(
          VocabularySyncProgress(
            progress: p,
            status: msg,
            downloadedTopics: tCount,
            downloadedWords: wCount,
          ),
        );
      }

      emit(0.15, 'Preparing saved lessons on your phone...', 0, 0);
      await _db.seedDefaultVocabularyIfEmpty();

      final online = await _cloud.backend.hasInternetAccess();
      _isOnline = online;
      if (!online) {
        await _reloadVocab();
        final done = VocabularySyncProgress(
          progress: 1.0,
          status: 'No internet detected — loaded your offline lessons.',
          downloadedTopics: _vocabTopics.length,
          downloadedWords: _vocabWords.length,
        );
        onProgress?.call(done);
        notifyListeners();
        return done;
      }

      emit(0.35, 'Checking for new verified Spanish lessons online...', 0, 0);
      int syncedTopics = 0;
      int syncedWords = 0;
      try {
        final cloudTopics = await _cloud.backend.fetchPublishedTopics();
        final result = await _upsertCloudTopicBatch(
          cloudTopics,
          onStep: (i, total, raw, tCount, wCount) {
            final topicId = (raw['id'] as String?) ?? '';
            final rawWords = (raw['words'] as List?) ?? const [];
            emit(
              0.40 + 0.55 * ((i + 1) / total),
              'Downloading "${raw['label'] ?? topicId}" (${rawWords.length} words)...',
              tCount,
              wCount,
            );
          },
        );
        syncedTopics = result.topics;
        syncedWords = result.words;
      } catch (_) {}

      await _reloadVocab();
      final finalProgress = VocabularySyncProgress(
        progress: 1.0,
        status: syncedTopics > 0
            ? 'Synced $syncedTopics updated lesson(s) ($syncedWords words) to your phone!'
            : 'All lessons on your phone are up to date!',
        downloadedTopics: _vocabTopics.length,
        downloadedWords: _vocabWords.length,
      );
      onProgress?.call(finalProgress);
      notifyListeners();
      return finalProgress;
    });
  }

  Future<SyncResult> backupNow({bool isAuto = false}) {
    return _enqueueSync<SyncResult>(() async {
      final profile = _profile;
      final myDeviceId = _deviceId;
      if (profile == null || myDeviceId == null) {
        return const SyncResult(
          success: false,
          message: 'Sign in first to save a cloud backup.',
        );
      }

      _isOnline = await _cloud.backend.hasInternetAccess();
      if (!_isOnline) {
        if (!isAuto) {
          await _db.insertActivityLog(
            ActivityLogRecord(
              uid: profile.uid,
              eventType: 'backup',
              title: 'Backup Waiting (No Internet)',
              details:
                  'Your progress is safely stored on this phone and will back up automatically once connected.',
              deviceId: myDeviceId,
              status: 'warning',
              createdAt: DateTime.now().toUtc(),
            ),
          );
          await _reloadUid(profile.uid);
          notifyListeners();
        }
        return const SyncResult(
          success: false,
          message: 'No internet connection. Progress is safe on this phone.',
        );
      }

      try {
        final conflict = await _cloud.checkSessionConflict(
          profile.uid,
          myDeviceId,
        );
        if (conflict != null) {
          _activeConflictDeviceName = conflict.otherDeviceName;
          notifyListeners();
          return SyncResult(
            success: false,
            message:
                'Account is active on ${conflict.otherDeviceName}. Switch to this device first before backing up.',
          );
        }

        _sessionToken ??= _uuid.v4();
        final localSnapshot = await _withDbLock(
          () => _db.exportSnapshot(profile.uid),
        );
        if (localSnapshot == null) {
          return const SyncResult(
            success: false,
            message: 'No saved progress found yet to back up.',
          );
        }

        AccountSnapshot toUpload = localSnapshot;
        final cloudDoc = await _cloud.backend.fetchUserDoc(profile.uid);
        if (cloudDoc != null) {
          final cloudSnapshot = _cloud.cloudMapToSnapshot(
            cloudDoc,
            localFallback: localSnapshot,
          );
          if (cloudSnapshot != null) {
            toUpload = _cloud.mergeSnapshots(
              local: localSnapshot,
              cloud: cloudSnapshot,
            );
          }
        }

        final now = DateTime.now().toUtc();
        final finalizedProfile = toUpload.profile.copyWith(
          lastBackupAt: now,
          activeDeviceId: myDeviceId,
          activeSessionToken: _sessionToken,
          pendingCoinsDelta: 0,
          pendingGemsDelta: 0,
          pendingExpDelta: 0,
          updatedAt: now,
        );
        final finalizedSnapshot = AccountSnapshot(
          profile: finalizedProfile,
          heroes: toUpload.heroes,
          achievements: toUpload.achievements,
          battleReports: toUpload.battleReports,
          recentLogs: localSnapshot.recentLogs,
        );

        await _cloud.backend.writeUserDoc(
          profile.uid,
          _cloud.snapshotToCloudMap(
            finalizedSnapshot,
            deviceId: myDeviceId,
            sessionToken: _sessionToken!,
          ),
          merge: true,
        );

        await _withDbLock(() async {
          final latestLocal = await _db.getProfile(profile.uid);
          final mutatedDuringUpload = latestLocal != null &&
              (latestLocal.updatedAt != localSnapshot.profile.updatedAt ||
                  latestLocal.coins != localSnapshot.profile.coins ||
                  latestLocal.gems != localSnapshot.profile.gems ||
                  latestLocal.exp != localSnapshot.profile.exp ||
                  latestLocal.level != localSnapshot.profile.level ||
                  latestLocal.pendingCoinsDelta !=
                      localSnapshot.profile.pendingCoinsDelta ||
                  latestLocal.pendingGemsDelta !=
                      localSnapshot.profile.pendingGemsDelta);
          if (mutatedDuringUpload) {
            await _db.saveProfile(
              latestLocal.copyWith(
                pendingCoinsDelta: latestLocal.pendingCoinsDelta -
                    localSnapshot.profile.pendingCoinsDelta,
                pendingGemsDelta: latestLocal.pendingGemsDelta -
                    localSnapshot.profile.pendingGemsDelta,
                pendingExpDelta: latestLocal.pendingExpDelta -
                    localSnapshot.profile.pendingExpDelta,
                lastBackupAt: now,
                activeDeviceId: myDeviceId,
                activeSessionToken: _sessionToken,
              ),
            );
          } else if (latestLocal != null) {
            await _db.saveProfile(
              latestLocal.copyWith(
                username: finalizedProfile.username,
                coins: finalizedProfile.coins,
                gems: finalizedProfile.gems,
                exp: finalizedProfile.exp,
                level: finalizedProfile.level,
                battlesWon: finalizedProfile.battlesWon > latestLocal.battlesWon
                    ? finalizedProfile.battlesWon
                    : latestLocal.battlesWon,
                totalMonstersDefeated: finalizedProfile.totalMonstersDefeated >
                        latestLocal.totalMonstersDefeated
                    ? finalizedProfile.totalMonstersDefeated
                    : latestLocal.totalMonstersDefeated,
                totalCorrectWords: finalizedProfile.totalCorrectWords >
                        latestLocal.totalCorrectWords
                    ? finalizedProfile.totalCorrectWords
                    : latestLocal.totalCorrectWords,
                bestStreak: finalizedProfile.bestStreak > latestLocal.bestStreak
                    ? finalizedProfile.bestStreak
                    : latestLocal.bestStreak,
                onboardingClaimed: finalizedProfile.onboardingClaimed ||
                    latestLocal.onboardingClaimed,
                tutorialCompleted: finalizedProfile.tutorialCompleted ||
                    latestLocal.tutorialCompleted,
                pendingCoinsDelta: 0,
                pendingGemsDelta: 0,
                pendingExpDelta: 0,
                lastBackupAt: now,
                activeDeviceId: myDeviceId,
                activeSessionToken: _sessionToken,
                updatedAt: now,
              ),
            );

            final latestHeroMap = {
              for (final h in await _db.getHeroes(profile.uid)) h.heroId: h,
            };
            for (final mergedHero in finalizedSnapshot.heroes) {
              final current = latestHeroMap[mergedHero.heroId];
              if (current == null ||
                  (mergedHero.isUnlocked && !current.isUnlocked) ||
                  mergedHero.level > current.level) {
                await _db.saveHero(
                  mergedHero.copyWith(
                    isUnlocked:
                        mergedHero.isUnlocked || (current?.isUnlocked ?? false),
                    level: current != null && current.level > mergedHero.level
                        ? current.level
                        : mergedHero.level,
                  ),
                );
              }
            }

            final latestAchMap = {
              for (final a in await _db.getAchievements(profile.uid))
                a.achievementId: a,
            };
            for (final mergedAch in finalizedSnapshot.achievements) {
              final current = latestAchMap[mergedAch.achievementId];
              if (current == null ||
                  mergedAch.currentProgress > current.currentProgress ||
                  (mergedAch.isClaimed && !current.isClaimed)) {
                await _db.saveAchievement(
                  mergedAch.copyWith(
                    currentProgress: current != null &&
                            current.currentProgress > mergedAch.currentProgress
                        ? current.currentProgress
                        : mergedAch.currentProgress,
                    isClaimed:
                        mergedAch.isClaimed || (current?.isClaimed ?? false),
                  ),
                );
              }
            }
          }

          await _db.insertActivityLog(
            ActivityLogRecord(
              uid: profile.uid,
              eventType: 'backup',
              title: isAuto ? 'Auto-Backup Completed' : 'Cloud Backup Completed',
              details:
                  'Backed up ${finalizedProfile.coins} coins, ${finalizedProfile.gems} gems, ${finalizedSnapshot.battleReports.length} reports.',
              deviceId: myDeviceId,
              status: 'success',
              createdAt: now,
            ),
          );

          await _reloadUid(profile.uid);
        });
        notifyListeners();
        return const SyncResult(
          success: true,
          message: 'Cloud backup completed successfully.',
        );
      } catch (_) {
        return const SyncResult(
          success: false,
          message:
              'Cloud backup could not finish right now. Everything saved on this phone is safe.',
        );
      }
    });
  }

  Future<SyncResult> restoreNow() {
    return _enqueueSync<SyncResult>(() async {
      final profile = _profile;
      final myDeviceId = _deviceId;
      if (profile == null || myDeviceId == null) {
        return const SyncResult(
          success: false,
          message: 'Sign in first to restore your online backup.',
        );
      }

      _isOnline = await _cloud.backend.hasInternetAccess();
      if (!_isOnline) {
        return const SyncResult(
          success: false,
          message: 'Internet connection is required to restore your online backup.',
        );
      }

      try {
        final cloudDoc = await _cloud.backend.fetchUserDoc(profile.uid);
        if (cloudDoc == null) {
          return const SyncResult(
            success: false,
            message: 'No online backup found yet for this account.',
          );
        }

        final localSnapshot = await _db.exportSnapshot(profile.uid);
        if (localSnapshot == null) {
          return const SyncResult(
            success: false,
            message: 'Unable to read saved profile on this phone.',
          );
        }

        final cloudSnapshot = _cloud.cloudMapToSnapshot(
          cloudDoc,
          localFallback: localSnapshot,
        );
        if (cloudSnapshot == null) {
          return const SyncResult(
            success: false,
            message: 'Cloud backup could not be read.',
          );
        }

        final now = DateTime.now().toUtc();
        final restored = AccountSnapshot(
          profile: cloudSnapshot.profile.copyWith(
            lastRestoreAt: now,
            activeDeviceId: myDeviceId,
            activeSessionToken: _sessionToken ?? profile.activeSessionToken,
            pendingCoinsDelta: 0,
            pendingGemsDelta: 0,
            pendingExpDelta: 0,
          ),
          heroes: cloudSnapshot.heroes,
          achievements: cloudSnapshot.achievements,
          battleReports: cloudSnapshot.battleReports,
          recentLogs: localSnapshot.recentLogs,
        );

        await _db.restoreSnapshot(restored);
        await _db.insertActivityLog(
          ActivityLogRecord(
            uid: profile.uid,
            eventType: 'restore',
            title: 'Cloud Restore Completed',
            details:
                'Restored ${restored.profile.coins} coins, ${restored.profile.gems} gems, and ${restored.heroes.where((h) => h.isUnlocked).length} unlocked heroes.',
            deviceId: myDeviceId,
            status: 'success',
            createdAt: now,
          ),
        );

        await _reloadUid(profile.uid);
        notifyListeners();
        return const SyncResult(
          success: true,
          message: 'Progress restored from your online backup.',
        );
      } catch (_) {
        return const SyncResult(
          success: false,
          message:
              'Cloud restore could not finish. Progress on this phone was kept safe.',
        );
      }
    });
  }

  // ---- Security Reporting & Notifications ----

  Future<ActionResult> submitSecurityReport({
    required String category,
    required String description,
  }) async {
    final profile = _profile;
    if (profile == null) {
      return const ActionResult(
        success: false,
        message: 'Please sign in before submitting a security report.',
      );
    }
    final clean = description.trim();
    if (clean.length < 8) {
      return const ActionResult(
        success: false,
        message: 'Please enter at least 8 characters describing the issue.',
      );
    }

    final now = DateTime.now().toUtc();
    await _db.insertActivityLog(
      ActivityLogRecord(
        uid: profile.uid,
        eventType: 'security',
        title: 'Incident Reported: $category',
        details: clean,
        deviceId: _deviceId,
        status: 'warning',
        createdAt: now,
      ),
    );

    if (_isOnline) {
      try {
        await _cloud.backend.addSecurityReport(profile.uid, {
          'uid': profile.uid,
          'category': category,
          'description': clean,
          'deviceId': _deviceId,
          'deviceName': _cloud.currentDeviceName,
          'createdAt': now.toIso8601String(),
        });
      } catch (_) {}
    }

    await _reloadUid(profile.uid);
    notifyListeners();
    return const ActionResult(
      success: true,
      message: 'Security report logged and submitted safely.',
    );
  }

  Future<void> markAllLogsRead() async {
    final profile = _profile;
    if (profile == null) return;
    await _db.markAllLogsRead(profile.uid);
    await _reloadUid(profile.uid);
    notifyListeners();
  }

  /// Signs out cleanly, releasing cloud session lock and clearing credentials.
  Future<void> signOut() async {
    final profile = _profile;
    final myDeviceId = _deviceId;
    _stopCloudWatchers();

    if (profile != null) {
      await _db.insertActivityLog(
        ActivityLogRecord(
          uid: profile.uid,
          eventType: 'auth',
          title: 'Signed Out',
          details: 'User logged out from ${_cloud.currentDeviceName}.',
          deviceId: myDeviceId,
          status: 'success',
          createdAt: DateTime.now().toUtc(),
        ),
      );
    }

    if (profile != null && myDeviceId != null && _isOnline) {
      await _cloud.releaseSessionLock(uid: profile.uid, deviceId: myDeviceId);
    }

    try {
      await _cloud.backend.signOut();
    } catch (_) {}

    await _db.setActiveUid(null);
    _profile = null;
    _heroRecords = [];
    _achievementRecords = [];
    _battleReports = [];
    _activityLogs = [];
    _sessionToken = null;
    _activeConflictDeviceName = null;
    _pendingConflictAuth = null;
    notifyListeners();
  }
}
