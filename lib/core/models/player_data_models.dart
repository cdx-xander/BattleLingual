/// Data models persisted in the local SQLite database and synced to Firestore.
class PlayerProfile {
  final String uid;
  final String email;
  final String username;
  final String? avatarPath;
  final String? avatarBase64;
  final int coins;
  final int gems;
  final int exp;
  final int level;
  final String equippedHeroId;
  final bool onboardingClaimed;
  final bool tutorialCompleted;
  final bool termsAccepted;
  final DateTime? termsAcceptedAt;
  final bool autoSyncEnabled;
  final String? activeDeviceId;
  final String? activeSessionToken;
  final DateTime? lastBackupAt;
  final DateTime? lastRestoreAt;
  final int battlesWon;
  final int totalMonstersDefeated;
  final int totalCorrectWords;
  final int bestStreak;
  final int pendingCoinsDelta;
  final int pendingGemsDelta;
  final int pendingExpDelta;
  final DateTime updatedAt;

  const PlayerProfile({
    required this.uid,
    required this.email,
    required this.username,
    this.avatarPath,
    this.avatarBase64,
    this.coins = 0,
    this.gems = 0,
    this.exp = 0,
    this.level = 1,
    this.equippedHeroId = 'aldric',
    this.onboardingClaimed = false,
    this.tutorialCompleted = false,
    this.termsAccepted = false,
    this.termsAcceptedAt,
    this.autoSyncEnabled = true,
    this.activeDeviceId,
    this.activeSessionToken,
    this.lastBackupAt,
    this.lastRestoreAt,
    this.battlesWon = 0,
    this.totalMonstersDefeated = 0,
    this.totalCorrectWords = 0,
    this.bestStreak = 0,
    this.pendingCoinsDelta = 0,
    this.pendingGemsDelta = 0,
    this.pendingExpDelta = 0,
    required this.updatedAt,
  });

  int get maxExp => 300 + (level - 1) * 200;

  PlayerProfile copyWith({
    String? email,
    String? username,
    String? avatarPath,
    bool clearAvatarPath = false,
    String? avatarBase64,
    bool clearAvatarBase64 = false,
    int? coins,
    int? gems,
    int? exp,
    int? level,
    String? equippedHeroId,
    bool? onboardingClaimed,
    bool? tutorialCompleted,
    bool? termsAccepted,
    DateTime? termsAcceptedAt,
    bool? autoSyncEnabled,
    String? activeDeviceId,
    String? activeSessionToken,
    DateTime? lastBackupAt,
    DateTime? lastRestoreAt,
    int? battlesWon,
    int? totalMonstersDefeated,
    int? totalCorrectWords,
    int? bestStreak,
    int? pendingCoinsDelta,
    int? pendingGemsDelta,
    int? pendingExpDelta,
    DateTime? updatedAt,
  }) {
    return PlayerProfile(
      uid: uid,
      email: email ?? this.email,
      username: username ?? this.username,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
      avatarBase64:
          clearAvatarBase64 ? null : (avatarBase64 ?? this.avatarBase64),
      coins: coins ?? this.coins,
      gems: gems ?? this.gems,
      exp: exp ?? this.exp,
      level: level ?? this.level,
      equippedHeroId: equippedHeroId ?? this.equippedHeroId,
      onboardingClaimed: onboardingClaimed ?? this.onboardingClaimed,
      tutorialCompleted: tutorialCompleted ?? this.tutorialCompleted,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      termsAcceptedAt: termsAcceptedAt ?? this.termsAcceptedAt,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      activeDeviceId: activeDeviceId ?? this.activeDeviceId,
      activeSessionToken: activeSessionToken ?? this.activeSessionToken,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      lastRestoreAt: lastRestoreAt ?? this.lastRestoreAt,
      battlesWon: battlesWon ?? this.battlesWon,
      totalMonstersDefeated:
          totalMonstersDefeated ?? this.totalMonstersDefeated,
      totalCorrectWords: totalCorrectWords ?? this.totalCorrectWords,
      bestStreak: bestStreak ?? this.bestStreak,
      pendingCoinsDelta: pendingCoinsDelta ?? this.pendingCoinsDelta,
      pendingGemsDelta: pendingGemsDelta ?? this.pendingGemsDelta,
      pendingExpDelta: pendingExpDelta ?? this.pendingExpDelta,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toSqlMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'avatar_path': avatarPath,
      'avatar_base64': avatarBase64,
      'coins': coins,
      'gems': gems,
      'exp': exp,
      'level': level,
      'equipped_hero_id': equippedHeroId,
      'onboarding_claimed': onboardingClaimed ? 1 : 0,
      'tutorial_completed': tutorialCompleted ? 1 : 0,
      'terms_accepted': termsAccepted ? 1 : 0,
      'terms_accepted_at': termsAcceptedAt?.toIso8601String(),
      'auto_sync_enabled': autoSyncEnabled ? 1 : 0,
      'active_device_id': activeDeviceId,
      'active_session_token': activeSessionToken,
      'last_backup_at': lastBackupAt?.toIso8601String(),
      'last_restore_at': lastRestoreAt?.toIso8601String(),
      'battles_won': battlesWon,
      'total_monsters_defeated': totalMonstersDefeated,
      'total_correct_words': totalCorrectWords,
      'best_streak': bestStreak,
      'pending_coins_delta': pendingCoinsDelta,
      'pending_gems_delta': pendingGemsDelta,
      'pending_exp_delta': pendingExpDelta,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory PlayerProfile.fromSqlMap(Map<String, Object?> map) {
    return PlayerProfile(
      uid: map['uid']! as String,
      email: (map['email'] as String?) ?? '',
      username: (map['username'] as String?) ?? 'Adventurer',
      avatarPath: map['avatar_path'] as String?,
      avatarBase64: map['avatar_base64'] as String?,
      coins: (map['coins'] as int?) ?? 0,
      gems: (map['gems'] as int?) ?? 0,
      exp: (map['exp'] as int?) ?? 0,
      level: (map['level'] as int?) ?? 1,
      equippedHeroId: (map['equipped_hero_id'] as String?) ?? 'aldric',
      onboardingClaimed: ((map['onboarding_claimed'] as int?) ?? 0) == 1,
      tutorialCompleted: ((map['tutorial_completed'] as int?) ?? 0) == 1,
      termsAccepted: ((map['terms_accepted'] as int?) ?? 0) == 1,
      termsAcceptedAt: _parseDate(map['terms_accepted_at'] as String?),
      autoSyncEnabled: ((map['auto_sync_enabled'] as int?) ?? 1) == 1,
      activeDeviceId: map['active_device_id'] as String?,
      activeSessionToken: map['active_session_token'] as String?,
      lastBackupAt: _parseDate(map['last_backup_at'] as String?),
      lastRestoreAt: _parseDate(map['last_restore_at'] as String?),
      battlesWon: (map['battles_won'] as int?) ?? 0,
      totalMonstersDefeated: (map['total_monsters_defeated'] as int?) ?? 0,
      totalCorrectWords: (map['total_correct_words'] as int?) ?? 0,
      bestStreak: (map['best_streak'] as int?) ?? 0,
      pendingCoinsDelta: (map['pending_coins_delta'] as int?) ?? 0,
      pendingGemsDelta: (map['pending_gems_delta'] as int?) ?? 0,
      pendingExpDelta: (map['pending_exp_delta'] as int?) ?? 0,
      updatedAt:
          _parseDate(map['updated_at'] as String?) ?? DateTime.now().toUtc(),
    );
  }
}

class HeroProgressRecord {
  final String uid;
  final String heroId;
  final bool isUnlocked;
  final int level;
  final DateTime updatedAt;

  const HeroProgressRecord({
    required this.uid,
    required this.heroId,
    required this.isUnlocked,
    required this.level,
    required this.updatedAt,
  });

  HeroProgressRecord copyWith({
    bool? isUnlocked,
    int? level,
    DateTime? updatedAt,
  }) {
    return HeroProgressRecord(
      uid: uid,
      heroId: heroId,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      level: level ?? this.level,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toSqlMap() => {
        'uid': uid,
        'hero_id': heroId,
        'is_unlocked': isUnlocked ? 1 : 0,
        'level': level,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory HeroProgressRecord.fromSqlMap(Map<String, Object?> map) {
    return HeroProgressRecord(
      uid: map['uid']! as String,
      heroId: map['hero_id']! as String,
      isUnlocked: ((map['is_unlocked'] as int?) ?? 0) == 1,
      level: (map['level'] as int?) ?? 1,
      updatedAt:
          _parseDate(map['updated_at'] as String?) ?? DateTime.now().toUtc(),
    );
  }
}

class AchievementProgressRecord {
  final String uid;
  final String achievementId;
  final int currentProgress;
  final bool isClaimed;
  final DateTime updatedAt;

  const AchievementProgressRecord({
    required this.uid,
    required this.achievementId,
    required this.currentProgress,
    required this.isClaimed,
    required this.updatedAt,
  });

  AchievementProgressRecord copyWith({
    int? currentProgress,
    bool? isClaimed,
    DateTime? updatedAt,
  }) {
    return AchievementProgressRecord(
      uid: uid,
      achievementId: achievementId,
      currentProgress: currentProgress ?? this.currentProgress,
      isClaimed: isClaimed ?? this.isClaimed,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toSqlMap() => {
        'uid': uid,
        'achievement_id': achievementId,
        'current_progress': currentProgress,
        'is_claimed': isClaimed ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory AchievementProgressRecord.fromSqlMap(Map<String, Object?> map) {
    return AchievementProgressRecord(
      uid: map['uid']! as String,
      achievementId: map['achievement_id']! as String,
      currentProgress: (map['current_progress'] as int?) ?? 0,
      isClaimed: ((map['is_claimed'] as int?) ?? 0) == 1,
      updatedAt:
          _parseDate(map['updated_at'] as String?) ?? DateTime.now().toUtc(),
    );
  }
}

class BattleReportRecord {
  final int? id;
  final String uid;
  final String mapId;
  final String mapName;
  final String topicId;
  final String topicLabel;
  final String heroId;
  final bool isVictory;
  final int monstersDefeated;
  final int totalMonsters;
  final int correctAnswers;
  final int wrongAnswers;
  final int coinsEarned;
  final int gemsEarned;
  final int expEarned;
  final DateTime createdAt;

  const BattleReportRecord({
    this.id,
    required this.uid,
    required this.mapId,
    required this.mapName,
    required this.topicId,
    required this.topicLabel,
    required this.heroId,
    required this.isVictory,
    required this.monstersDefeated,
    required this.totalMonsters,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.coinsEarned,
    required this.gemsEarned,
    required this.expEarned,
    required this.createdAt,
  });

  String get dedupeKey =>
      '${createdAt.toIso8601String()}|$mapId|$topicId|$correctAnswers|$wrongAnswers';

  Map<String, Object?> toSqlMap() => {
        if (id != null) 'id': id,
        'uid': uid,
        'map_id': mapId,
        'map_name': mapName,
        'topic_id': topicId,
        'topic_label': topicLabel,
        'hero_id': heroId,
        'is_victory': isVictory ? 1 : 0,
        'monsters_defeated': monstersDefeated,
        'total_monsters': totalMonsters,
        'correct_answers': correctAnswers,
        'wrong_answers': wrongAnswers,
        'coins_earned': coinsEarned,
        'gems_earned': gemsEarned,
        'exp_earned': expEarned,
        'created_at': createdAt.toIso8601String(),
      };

  factory BattleReportRecord.fromSqlMap(Map<String, Object?> map) {
    return BattleReportRecord(
      id: map['id'] as int?,
      uid: map['uid']! as String,
      mapId: (map['map_id'] as String?) ?? '',
      mapName: (map['map_name'] as String?) ?? 'Arena',
      topicId: (map['topic_id'] as String?) ?? '',
      topicLabel: (map['topic_label'] as String?) ?? 'Vocabulary',
      heroId: (map['hero_id'] as String?) ?? 'aldric',
      isVictory: ((map['is_victory'] as int?) ?? 0) == 1,
      monstersDefeated: (map['monsters_defeated'] as int?) ?? 0,
      totalMonsters: (map['total_monsters'] as int?) ?? 5,
      correctAnswers: (map['correct_answers'] as int?) ?? 0,
      wrongAnswers: (map['wrong_answers'] as int?) ?? 0,
      coinsEarned: (map['coins_earned'] as int?) ?? 0,
      gemsEarned: (map['gems_earned'] as int?) ?? 0,
      expEarned: (map['exp_earned'] as int?) ?? 0,
      createdAt:
          _parseDate(map['created_at'] as String?) ?? DateTime.now().toUtc(),
    );
  }
}

class ActivityLogRecord {
  final int? id;
  final String uid;
  final String eventType;
  final String title;
  final String details;
  final String? deviceId;
  final String status; // 'success' | 'warning' | 'error'
  final bool isRead;
  final DateTime createdAt;

  const ActivityLogRecord({
    this.id,
    required this.uid,
    required this.eventType,
    required this.title,
    required this.details,
    this.deviceId,
    this.status = 'success',
    this.isRead = false,
    required this.createdAt,
  });

  Map<String, Object?> toSqlMap() => {
        if (id != null) 'id': id,
        'uid': uid,
        'event_type': eventType,
        'title': title,
        'details': details,
        'device_id': deviceId,
        'status': status,
        'is_read': isRead ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory ActivityLogRecord.fromSqlMap(Map<String, Object?> map) {
    return ActivityLogRecord(
      id: map['id'] as int?,
      uid: map['uid']! as String,
      eventType: (map['event_type'] as String?) ?? 'info',
      title: (map['title'] as String?) ?? '',
      details: (map['details'] as String?) ?? '',
      deviceId: map['device_id'] as String?,
      status: (map['status'] as String?) ?? 'success',
      isRead: ((map['is_read'] as int?) ?? 0) == 1,
      createdAt:
          _parseDate(map['created_at'] as String?) ?? DateTime.now().toUtc(),
    );
  }
}

class AccountSnapshot {
  final PlayerProfile profile;
  final List<HeroProgressRecord> heroes;
  final List<AchievementProgressRecord> achievements;
  final List<BattleReportRecord> battleReports;
  final List<ActivityLogRecord> recentLogs;

  const AccountSnapshot({
    required this.profile,
    required this.heroes,
    required this.achievements,
    required this.battleReports,
    this.recentLogs = const [],
  });
}

DateTime? _parseDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toUtc();
}

class VocabularyTopicRecord {
  final String id;
  final String language;
  final String label;
  final String spanishTitle;
  final String iconImage;
  final int version;
  final String status;
  final DateTime updatedAt;

  const VocabularyTopicRecord({
    required this.id,
    this.language = 'es',
    required this.label,
    required this.spanishTitle,
    this.iconImage = '',
    required this.version,
    this.status = 'published',
    required this.updatedAt,
  });

  Map<String, Object?> toSqlMap() => {
        'id': id,
        'language': language,
        'label': label,
        'spanish_title': spanishTitle,
        'icon_image': iconImage,
        'version': version,
        'status': status,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory VocabularyTopicRecord.fromSqlMap(Map<String, Object?> map) {
    return VocabularyTopicRecord(
      id: map['id']! as String,
      language: (map['language'] as String?) ?? 'es',
      label: (map['label'] as String?) ?? '',
      spanishTitle: (map['spanish_title'] as String?) ?? '',
      iconImage: (map['icon_image'] as String?) ?? '',
      version: (map['version'] as int?) ?? 1,
      status: (map['status'] as String?) ?? 'published',
      updatedAt:
          _parseDate(map['updated_at'] as String?) ?? DateTime.now().toUtc(),
    );
  }
}

class VocabularyWordRecord {
  final String id;
  final String topicId;
  final String spanish;
  final String english;
  final String phonetic;
  final String partOfSpeech;
  final String exampleSpanish;
  final String exampleEnglish;
  final bool deeplVerified;
  final String status;
  final int wrongCount;
  final int reviewStage;
  final DateTime? nextReviewAt;
  final DateTime? lastAnsweredAt;

  const VocabularyWordRecord({
    required this.id,
    required this.topicId,
    required this.spanish,
    required this.english,
    required this.phonetic,
    required this.partOfSpeech,
    required this.exampleSpanish,
    required this.exampleEnglish,
    this.deeplVerified = false,
    this.status = 'approved',
    this.wrongCount = 0,
    this.reviewStage = 0,
    this.nextReviewAt,
    this.lastAnsweredAt,
  });

  bool get isDueForReview =>
      wrongCount > 0 &&
      (nextReviewAt == null || !nextReviewAt!.isAfter(DateTime.now().toUtc()));

  Map<String, Object?> toSqlMap() => {
        'id': id,
        'topic_id': topicId,
        'spanish': spanish,
        'english': english,
        'phonetic': phonetic,
        'part_of_speech': partOfSpeech,
        'example_spanish': exampleSpanish,
        'example_english': exampleEnglish,
        'deepl_verified': deeplVerified ? 1 : 0,
        'status': status,
        'wrong_count': wrongCount,
        'review_stage': reviewStage,
        'next_review_at': nextReviewAt?.toIso8601String(),
        'last_answered_at': lastAnsweredAt?.toIso8601String(),
      };

  factory VocabularyWordRecord.fromSqlMap(Map<String, Object?> map) {
    return VocabularyWordRecord(
      id: map['id']! as String,
      topicId: (map['topic_id'] as String?) ?? 'greetings',
      spanish: (map['spanish'] as String?) ?? '',
      english: (map['english'] as String?) ?? '',
      phonetic: (map['phonetic'] as String?) ?? '',
      partOfSpeech: (map['part_of_speech'] as String?) ?? 'Word',
      exampleSpanish: (map['example_spanish'] as String?) ?? '',
      exampleEnglish: (map['example_english'] as String?) ?? '',
      deeplVerified: ((map['deepl_verified'] as int?) ?? 0) == 1,
      status: (map['status'] as String?) ?? 'approved',
      wrongCount: (map['wrong_count'] as int?) ?? 0,
      reviewStage: (map['review_stage'] as int?) ?? 0,
      nextReviewAt: _parseDate(map['next_review_at'] as String?),
      lastAnsweredAt: _parseDate(map['last_answered_at'] as String?),
    );
  }
}
