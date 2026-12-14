import 'dart:async';

import 'package:battlelingual/core/models/player_data_models.dart';
import 'package:battlelingual/features/achievements/models/achievement_item.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

/// Relational SQLite database managing player profiles, hero unlocks/levels,
/// achievements, battle reports, activity/backup/restore logs, downloaded topics/words,
/// and device state.
class AppDatabase {
  static const String _dbName = 'battlelingual_v1.db';
  static const int _dbVersion = 3;
  static const Uuid _uuid = Uuid();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  Completer<Database>? _opening;
  String? _overridePath;

  AppDatabase._();

  /// Overrides database path (e.g. `inMemoryDatabasePath`) for tests.
  Future<void> resetForTesting({String? path}) async {
    await close();
    _overridePath = path;
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    if (_opening != null) return _opening!.future;

    final completer = Completer<Database>();
    _opening = completer;
    try {
      final dbPath = _overridePath ??
          p.join(await getDatabasesPath(), _dbName);
      final opened = await openDatabase(
        dbPath,
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
      _db = opened;
      completer.complete(opened);
      return opened;
    } catch (e, st) {
      completer.completeError(e, st);
      rethrow;
    } finally {
      _opening = null;
    }
  }

  Future<void> close() async {
    final current = _db;
    _db = null;
    if (current != null && current.isOpen) {
      await current.close();
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE player_profiles (
        uid TEXT PRIMARY KEY,
        email TEXT NOT NULL DEFAULT '',
        username TEXT NOT NULL,
        avatar_path TEXT,
        avatar_base64 TEXT,
        coins INTEGER NOT NULL DEFAULT 0 CHECK (coins >= 0),
        gems INTEGER NOT NULL DEFAULT 0 CHECK (gems >= 0),
        exp INTEGER NOT NULL DEFAULT 0 CHECK (exp >= 0),
        level INTEGER NOT NULL DEFAULT 1 CHECK (level >= 1),
        equipped_hero_id TEXT NOT NULL DEFAULT 'aldric',
        onboarding_claimed INTEGER NOT NULL DEFAULT 0,
        tutorial_completed INTEGER NOT NULL DEFAULT 0,
        terms_accepted INTEGER NOT NULL DEFAULT 0,
        terms_accepted_at TEXT,
        auto_sync_enabled INTEGER NOT NULL DEFAULT 1,
        active_device_id TEXT,
        active_session_token TEXT,
        last_backup_at TEXT,
        last_restore_at TEXT,
        battles_won INTEGER NOT NULL DEFAULT 0,
        total_monsters_defeated INTEGER NOT NULL DEFAULT 0,
        total_correct_words INTEGER NOT NULL DEFAULT 0,
        best_streak INTEGER NOT NULL DEFAULT 0,
        pending_coins_delta INTEGER NOT NULL DEFAULT 0,
        pending_gems_delta INTEGER NOT NULL DEFAULT 0,
        pending_exp_delta INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE player_heroes (
        uid TEXT NOT NULL,
        hero_id TEXT NOT NULL,
        is_unlocked INTEGER NOT NULL DEFAULT 0,
        level INTEGER NOT NULL DEFAULT 1 CHECK (level >= 1),
        updated_at TEXT NOT NULL,
        PRIMARY KEY (uid, hero_id),
        FOREIGN KEY (uid) REFERENCES player_profiles(uid) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE player_achievements (
        uid TEXT NOT NULL,
        achievement_id TEXT NOT NULL,
        current_progress INTEGER NOT NULL DEFAULT 0 CHECK (current_progress >= 0),
        is_claimed INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (uid, achievement_id),
        FOREIGN KEY (uid) REFERENCES player_profiles(uid) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE battle_reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uid TEXT NOT NULL,
        map_id TEXT NOT NULL,
        map_name TEXT NOT NULL,
        topic_id TEXT NOT NULL,
        topic_label TEXT NOT NULL,
        hero_id TEXT NOT NULL,
        is_victory INTEGER NOT NULL,
        monsters_defeated INTEGER NOT NULL,
        total_monsters INTEGER NOT NULL,
        correct_answers INTEGER NOT NULL,
        wrong_answers INTEGER NOT NULL,
        coins_earned INTEGER NOT NULL,
        gems_earned INTEGER NOT NULL,
        exp_earned INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (uid) REFERENCES player_profiles(uid) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE activity_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uid TEXT NOT NULL,
        event_type TEXT NOT NULL,
        title TEXT NOT NULL,
        details TEXT NOT NULL,
        device_id TEXT,
        status TEXT NOT NULL DEFAULT 'success',
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (uid) REFERENCES player_profiles(uid) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE app_session_state (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE vocabulary_topics (
        id TEXT PRIMARY KEY,
        language TEXT NOT NULL DEFAULT 'es',
        label TEXT NOT NULL,
        spanish_title TEXT NOT NULL,
        icon_image TEXT NOT NULL DEFAULT '',
        version INTEGER NOT NULL DEFAULT 1,
        status TEXT NOT NULL DEFAULT 'published',
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE vocabulary_words (
        id TEXT PRIMARY KEY,
        topic_id TEXT NOT NULL,
        spanish TEXT NOT NULL,
        english TEXT NOT NULL,
        phonetic TEXT NOT NULL DEFAULT '',
        part_of_speech TEXT NOT NULL DEFAULT 'Word',
        example_spanish TEXT NOT NULL DEFAULT '',
        example_english TEXT NOT NULL DEFAULT '',
        deepl_verified INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'approved',
        wrong_count INTEGER NOT NULL DEFAULT 0,
        review_stage INTEGER NOT NULL DEFAULT 0,
        next_review_at TEXT,
        last_answered_at TEXT,
        FOREIGN KEY (topic_id) REFERENCES vocabulary_topics(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_battle_reports_uid_date ON battle_reports(uid, created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_activity_logs_uid_date ON activity_logs(uid, created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_vocab_words_topic ON vocabulary_words(topic_id)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE player_profiles ADD COLUMN tutorial_completed INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('''
        CREATE TABLE IF NOT EXISTS vocabulary_topics (
          id TEXT PRIMARY KEY,
          language TEXT NOT NULL DEFAULT 'es',
          label TEXT NOT NULL,
          spanish_title TEXT NOT NULL,
          icon_image TEXT NOT NULL DEFAULT '',
          version INTEGER NOT NULL DEFAULT 1,
          status TEXT NOT NULL DEFAULT 'published',
          updated_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS vocabulary_words (
          id TEXT PRIMARY KEY,
          topic_id TEXT NOT NULL,
          spanish TEXT NOT NULL,
          english TEXT NOT NULL,
          phonetic TEXT NOT NULL DEFAULT '',
          part_of_speech TEXT NOT NULL DEFAULT 'Word',
          example_spanish TEXT NOT NULL DEFAULT '',
          example_english TEXT NOT NULL DEFAULT '',
          deepl_verified INTEGER NOT NULL DEFAULT 0,
          status TEXT NOT NULL DEFAULT 'approved',
          wrong_count INTEGER NOT NULL DEFAULT 0,
          review_stage INTEGER NOT NULL DEFAULT 0,
          next_review_at TEXT,
          last_answered_at TEXT,
          FOREIGN KEY (topic_id) REFERENCES vocabulary_topics(id) ON DELETE CASCADE
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_vocab_words_topic ON vocabulary_words(topic_id)',
      );
    }
    if (oldVersion < 3) {
      final cols = await db.rawQuery('PRAGMA table_info(vocabulary_topics)');
      final hasIconImage = cols.any((c) => c['name'] == 'icon_image');
      if (!hasIconImage) {
        await db.execute(
          "ALTER TABLE vocabulary_topics ADD COLUMN icon_image TEXT NOT NULL DEFAULT ''",
        );
      }
    }
  }

  /// Validates and sanitizes a player username before saving.
  static String? validateUsername(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
    if (cleaned.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    if (cleaned.length > 20) {
      return 'Name must be 20 characters or less.';
    }
    return null;
  }

  static String sanitizeUsername(String raw, {String fallback = 'Adventurer'}) {
    final cleaned = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
    if (cleaned.isEmpty) return fallback;
    return cleaned.length > 20 ? cleaned.substring(0, 20) : cleaned;
  }

  // ---- Session Key-Value Helpers ----

  Future<String?> getSessionValue(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_session_state',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSessionValue(String key, String? value) async {
    final db = await database;
    if (value == null) {
      await db.delete(
        'app_session_state',
        where: 'key = ?',
        whereArgs: [key],
      );
    } else {
      await db.insert(
        'app_session_state',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<String> getOrCreateDeviceId() async {
    final existing = await getSessionValue('device_id');
    if (existing != null && existing.isNotEmpty) return existing;
    final created = _uuid.v4();
    await setSessionValue('device_id', created);
    return created;
  }

  Future<String?> getActiveUid() => getSessionValue('active_uid');

  Future<void> setActiveUid(String? uid) => setSessionValue('active_uid', uid);

  // ---- Account Provisioning & Profile CRUD ----

  Future<PlayerProfile?> getProfile(String uid) async {
    final db = await database;
    final rows = await db.query(
      'player_profiles',
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PlayerProfile.fromSqlMap(rows.first);
  }

  /// Ensures a profile and all child hero/achievement rows exist in SQLite.
  /// Only Aldric starts unlocked; all achievements start at 0 progress.
  Future<PlayerProfile> ensureAccountInitialized({
    required String uid,
    required String email,
    required String displayName,
    bool termsAccepted = false,
    DateTime? termsAcceptedAt,
  }) async {
    final db = await database;
    final now = DateTime.now().toUtc();

    return db.transaction((txn) async {
      final existingRows = await txn.query(
        'player_profiles',
        where: 'uid = ?',
        whereArgs: [uid],
        limit: 1,
      );

      late PlayerProfile profile;
      if (existingRows.isEmpty) {
        profile = PlayerProfile(
          uid: uid,
          email: email,
          username: sanitizeUsername(displayName),
          coins: 0,
          gems: 0,
          exp: 0,
          level: 1,
          equippedHeroId: 'aldric',
          onboardingClaimed: false,
          termsAccepted: termsAccepted,
          termsAcceptedAt: termsAcceptedAt ?? (termsAccepted ? now : null),
          autoSyncEnabled: true,
          updatedAt: now,
        );
        await txn.insert(
          'player_profiles',
          profile.toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      } else {
        profile = PlayerProfile.fromSqlMap(existingRows.first);
        if (termsAccepted && !profile.termsAccepted) {
          profile = profile.copyWith(
            termsAccepted: true,
            termsAcceptedAt: termsAcceptedAt ?? now,
            email: email.isNotEmpty ? email : profile.email,
            updatedAt: now,
          );
          await txn.update(
            'player_profiles',
            profile.toSqlMap(),
            where: 'uid = ?',
            whereArgs: [uid],
          );
        }
      }

      // Ensure all default heroes exist (only Aldric unlocked initially).
      for (final hero in defaultLobbyHeroes) {
        await txn.insert(
          'player_heroes',
          HeroProgressRecord(
            uid: uid,
            heroId: hero.id,
            isUnlocked: hero.id == 'aldric',
            level: 1,
            updatedAt: now,
          ).toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      // Ensure all achievement rows exist; hero collection starts with Aldric (1 hero).
      for (final ach in defaultAchievements) {
        final initialProgress =
            (ach.id == 'hero_recruiter' || ach.id == 'legend_roster') ? 1 : 0;
        await txn.insert(
          'player_achievements',
          AchievementProgressRecord(
            uid: uid,
            achievementId: ach.id,
            currentProgress: initialProgress,
            isClaimed: false,
            updatedAt: now,
          ).toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      return profile;
    });
  }

  Future<void> saveProfile(PlayerProfile profile) async {
    final db = await database;
    final map = profile.toSqlMap();
    final updatedRows = await db.update(
      'player_profiles',
      map,
      where: 'uid = ?',
      whereArgs: [profile.uid],
    );
    if (updatedRows == 0) {
      await db.insert(
        'player_profiles',
        map,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    }
  }

  // ---- Heroes CRUD ----

  Future<List<HeroProgressRecord>> getHeroes(String uid) async {
    final db = await database;
    final rows = await db.query(
      'player_heroes',
      where: 'uid = ?',
      whereArgs: [uid],
    );
    return rows.map(HeroProgressRecord.fromSqlMap).toList();
  }

  Future<void> saveHero(HeroProgressRecord record) async {
    final db = await database;
    await db.insert(
      'player_heroes',
      record.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---- Achievements CRUD ----

  Future<List<AchievementProgressRecord>> getAchievements(String uid) async {
    final db = await database;
    final rows = await db.query(
      'player_achievements',
      where: 'uid = ?',
      whereArgs: [uid],
    );
    return rows.map(AchievementProgressRecord.fromSqlMap).toList();
  }

  Future<void> saveAchievement(AchievementProgressRecord record) async {
    final db = await database;
    await db.insert(
      'player_achievements',
      record.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---- Battle Reports CRUD ----

  Future<int> insertBattleReport(BattleReportRecord report) async {
    final db = await database;
    return db.insert('battle_reports', report.toSqlMap());
  }

  Future<List<BattleReportRecord>> getBattleReports(
    String uid, {
    String? searchQuery,
    bool? victoryFilter,
    int limit = 100,
  }) async {
    final db = await database;
    final whereParts = <String>['uid = ?'];
    final args = <Object?>[uid];

    if (victoryFilter != null) {
      whereParts.add('is_victory = ?');
      args.add(victoryFilter ? 1 : 0);
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim().toLowerCase()}%';
      whereParts.add('(LOWER(map_name) LIKE ? OR LOWER(topic_label) LIKE ?)');
      args.add(q);
      args.add(q);
    }

    final rows = await db.query(
      'battle_reports',
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(BattleReportRecord.fromSqlMap).toList();
  }

  Future<void> deleteBattleReport(String uid, int reportId) async {
    final db = await database;
    await db.delete(
      'battle_reports',
      where: 'id = ? AND uid = ?',
      whereArgs: [reportId, uid],
    );
  }

  Future<void> clearBattleReports(String uid) async {
    final db = await database;
    await db.delete(
      'battle_reports',
      where: 'uid = ?',
      whereArgs: [uid],
    );
  }

  // ---- Activity / Backup / Restore / Security Logs CRUD ----

  Future<int> insertActivityLog(ActivityLogRecord log) async {
    final db = await database;
    return db.insert('activity_logs', log.toSqlMap());
  }

  Future<List<ActivityLogRecord>> getActivityLogs(
    String uid, {
    String? eventTypeFilter,
    String? searchQuery,
    int limit = 120,
  }) async {
    final db = await database;
    final whereParts = <String>['uid = ?'];
    final args = <Object?>[uid];

    if (eventTypeFilter != null && eventTypeFilter.isNotEmpty) {
      whereParts.add('event_type = ?');
      args.add(eventTypeFilter);
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim().toLowerCase()}%';
      whereParts.add('(LOWER(title) LIKE ? OR LOWER(details) LIKE ?)');
      args.add(q);
      args.add(q);
    }

    final rows = await db.query(
      'activity_logs',
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(ActivityLogRecord.fromSqlMap).toList();
  }

  Future<void> markAllLogsRead(String uid) async {
    final db = await database;
    await db.update(
      'activity_logs',
      {'is_read': 1},
      where: 'uid = ? AND is_read = 0',
      whereArgs: [uid],
    );
  }

  // ---- Full Snapshot Export & Restore ----

  Future<AccountSnapshot?> exportSnapshot(String uid) async {
    final profile = await getProfile(uid);
    if (profile == null) return null;
    final heroes = await getHeroes(uid);
    final achievements = await getAchievements(uid);
    final reports = await getBattleReports(uid, limit: 100);
    final logs = await getActivityLogs(uid, limit: 25);
    return AccountSnapshot(
      profile: profile,
      heroes: heroes,
      achievements: achievements,
      battleReports: reports,
      recentLogs: logs,
    );
  }

  Future<void> restoreSnapshot(AccountSnapshot snapshot) async {
    final db = await database;
    final uid = snapshot.profile.uid;

    await db.transaction((txn) async {
      final profileMap = snapshot.profile.toSqlMap();
      final updatedCount = await txn.update(
        'player_profiles',
        profileMap,
        where: 'uid = ?',
        whereArgs: [uid],
      );
      if (updatedCount == 0) {
        await txn.insert(
          'player_profiles',
          profileMap,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }

      for (final hero in snapshot.heroes) {
        await txn.insert(
          'player_heroes',
          hero.toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final ach in snapshot.achievements) {
        await txn.insert(
          'player_achievements',
          ach.toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // Deduplicate battle reports cleanly.
      final existingRows = await txn.query(
        'battle_reports',
        where: 'uid = ?',
        whereArgs: [uid],
      );
      final existingKeys = existingRows
          .map(BattleReportRecord.fromSqlMap)
          .map((r) => r.dedupeKey)
          .toSet();

      for (final report in snapshot.battleReports) {
        if (existingKeys.contains(report.dedupeKey)) continue;
        final map = report.toSqlMap()..remove('id');
        await txn.insert('battle_reports', map);
        existingKeys.add(report.dedupeKey);
      }
    });
  }

  // ---- Downloaded Topics, Words & Spaced Review CRUD ----

  Future<void> seedDefaultVocabularyIfEmpty() async {
    final db = await database;
    final countRows =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM vocabulary_words');
    final existingCount = (countRows.first['cnt'] as int?) ?? 0;
    if (existingCount > 0) return;

    final now = DateTime.now().toUtc();
    await db.transaction((txn) async {
      for (final cat in LibraryCategory.values) {
        await txn.insert(
          'vocabulary_topics',
          VocabularyTopicRecord(
            id: cat.name,
            language: 'es',
            label: cat.label,
            spanishTitle: cat.spanishTitle,
            version: 1,
            status: 'published',
            updatedAt: now,
          ).toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      for (final item in defaultSpanishLibraryWords) {
        await txn.insert(
          'vocabulary_words',
          VocabularyWordRecord(
            id: item.id,
            topicId: item.category.name,
            spanish: item.spanish,
            english: item.english,
            phonetic: item.phonetic,
            partOfSpeech: item.partOfSpeech,
            exampleSpanish: item.exampleSpanish,
            exampleEnglish: item.exampleEnglish,
            deeplVerified: true,
            status: 'approved',
            reviewStage: item.isMastered ? 1 : 0,
          ).toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  Future<List<VocabularyTopicRecord>> getVocabularyTopics() async {
    final db = await database;
    final rows = await db.query('vocabulary_topics', orderBy: 'id ASC');
    return rows.map(VocabularyTopicRecord.fromSqlMap).toList();
  }

  /// Updates the status (e.g. 'draft' vs 'published') of cached topics.
  Future<void> markTopicsStatus(List<String> topicIds, String status) async {
    if (topicIds.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(topicIds.length, '?').join(', ');
    await db.update(
      'vocabulary_topics',
      {'status': status},
      where: 'id IN ($placeholders)',
      whereArgs: topicIds,
    );
  }

  Future<List<VocabularyWordRecord>> getVocabularyWords({
    String? topicId,
  }) async {
    final db = await database;
    final rows = await db.query(
      'vocabulary_words',
      where: topicId != null ? 'topic_id = ?' : null,
      whereArgs: topicId != null ? [topicId] : null,
      orderBy: 'id ASC',
    );
    return rows.map(VocabularyWordRecord.fromSqlMap).toList();
  }

  Future<void> upsertTopicFromCloud(
    VocabularyTopicRecord topic,
    List<VocabularyWordRecord> words,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      final existingWords = await txn.query(
        'vocabulary_words',
        where: 'topic_id = ?',
        whereArgs: [topic.id],
      );
      final reviewStateById = <String, VocabularyWordRecord>{
        for (final row in existingWords)
          (row['id']! as String): VocabularyWordRecord.fromSqlMap(row),
      };

      final topicMap = topic.toSqlMap();
      final topicUpdated = await txn.update(
        'vocabulary_topics',
        topicMap,
        where: 'id = ?',
        whereArgs: [topic.id],
      );
      if (topicUpdated == 0) {
        await txn.insert(
          'vocabulary_topics',
          topicMap,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }

      // Remove words deleted by admin/staff in the published topic.
      final incomingIds = words.map((w) => w.id).toSet();
      for (final oldId in reviewStateById.keys) {
        if (!incomingIds.contains(oldId)) {
          await txn.delete(
            'vocabulary_words',
            where: 'id = ?',
            whereArgs: [oldId],
          );
        }
      }

      for (final word in words) {
        final prev = reviewStateById[word.id];
        final mergedWord = VocabularyWordRecord(
          id: word.id,
          topicId: topic.id,
          spanish: word.spanish,
          english: word.english,
          phonetic: word.phonetic,
          partOfSpeech: word.partOfSpeech,
          exampleSpanish: word.exampleSpanish,
          exampleEnglish: word.exampleEnglish,
          deeplVerified: word.deeplVerified,
          status: word.status,
          wrongCount: prev?.wrongCount ?? word.wrongCount,
          reviewStage: prev?.reviewStage ?? word.reviewStage,
          nextReviewAt: prev?.nextReviewAt ?? word.nextReviewAt,
          lastAnsweredAt: prev?.lastAnsweredAt ?? word.lastAnsweredAt,
        );
        await txn.insert(
          'vocabulary_words',
          mergedWord.toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Updates mastery flag for a word in SQLite when toggled in the Library.
  Future<void> setWordMastered({
    required String wordId,
    required bool isMastered,
  }) async {
    final db = await database;
    await db.update(
      'vocabulary_words',
      {
        'wrong_count': isMastered ? 0 : 0,
        'review_stage': isMastered ? 1 : 0,
        if (isMastered) 'next_review_at': null,
      },
      where: 'id = ?',
      whereArgs: [wordId],
    );
  }

  /// Records spaced review state using intervals [1, 3, 7, 14] days on missed words.
  Future<void> recordWordReview({
    required String wordId,
    required bool isCorrect,
  }) async {
    final db = await database;
    final rows = await db.query(
      'vocabulary_words',
      where: 'id = ?',
      whereArgs: [wordId],
      limit: 1,
    );
    if (rows.isEmpty) return;

    final existing = VocabularyWordRecord.fromSqlMap(rows.first);
    final now = DateTime.now().toUtc();
    const intervals = [1, 3, 7, 14];

    late int nextStage;
    late int nextWrongCount;
    DateTime? nextReviewAt;

    if (isCorrect) {
      if (existing.wrongCount > 0) {
        nextWrongCount = existing.wrongCount - 1;
        nextStage = (existing.reviewStage + 1).clamp(1, intervals.length);
        final intervalDays = intervals[(nextStage - 1).clamp(0, intervals.length - 1)];
        nextReviewAt = now.add(Duration(days: intervalDays));
      } else {
        nextStage = existing.reviewStage > 0 ? existing.reviewStage : 1;
        nextWrongCount = 0;
        nextReviewAt = null;
      }
    } else {
      nextWrongCount = existing.wrongCount + 1;
      nextStage = 0;
      nextReviewAt = now;
    }

    await db.update(
      'vocabulary_words',
      {
        'wrong_count': nextWrongCount,
        'review_stage': nextStage,
        'next_review_at': nextReviewAt?.toIso8601String(),
        'last_answered_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [wordId],
    );
  }
}
