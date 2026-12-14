import 'dart:async';
import 'dart:io';

import 'package:battlelingual/core/models/player_data_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthAccountInfo {
  final String uid;
  final String email;
  final String displayName;

  const AuthAccountInfo({
    required this.uid,
    required this.email,
    required this.displayName,
  });
}

class DeviceConflictInfo {
  final String otherDeviceId;
  final String otherDeviceName;
  final DateTime lastSeenAt;

  const DeviceConflictInfo({
    required this.otherDeviceId,
    required this.otherDeviceName,
    required this.lastSeenAt,
  });
}

class CloudSignInFailure implements Exception {
  final String message;
  const CloudSignInFailure(this.message);

  @override
  String toString() => message;
}

/// Abstract backend over Firebase Auth + Google Sign-In + Firestore so tests
/// can verify sync, merge, and 2-device conflict behavior deterministically.
abstract class CloudBackend {
  AuthAccountInfo? get currentAuthUser;
  Future<AuthAccountInfo> signInWithGoogle();
  Future<void> signOut();
  Future<Map<String, dynamic>?> fetchUserDoc(String uid);
  Future<void> writeUserDoc(
    String uid,
    Map<String, dynamic> data, {
    bool merge = true,
  });
  Stream<Map<String, dynamic>?> watchUserDoc(String uid);
  Future<void> addSecurityReport(String uid, Map<String, dynamic> report);
  Future<List<Map<String, dynamic>>> fetchPublishedTopics();
  Stream<List<Map<String, dynamic>>> watchPublishedTopics();
  Future<bool> hasInternetAccess();
  Stream<bool> get onConnectivityChanged;
}

class _FirebaseCloudBackend implements CloudBackend {
  static const String _webServerClientId =
      '81323183146-7qv8oemsfv5f0ktqor1vn08rp9mkfto1.apps.googleusercontent.com';

  bool _googleInitialized = false;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  AuthAccountInfo? get currentAuthUser {
    if (Firebase.apps.isEmpty) return null;
    final user = _auth.currentUser;
    if (user == null) return null;
    return AuthAccountInfo(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? 'Adventurer',
    );
  }

  Future<void> _ensureGoogleInit() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: _webServerClientId,
    );
    _googleInitialized = true;
  }

  @override
  Future<AuthAccountInfo> signInWithGoogle() async {
    try {
      await _ensureGoogleInit();
      final account = await GoogleSignIn.instance.authenticate();
      final tokens = account.authentication;
      if (tokens.idToken == null || tokens.idToken!.isEmpty) {
        throw const CloudSignInFailure(
          'Google sign-in did not return a valid identity token.',
        );
      }

      String? accessToken;
      try {
        final authz = await account.authorizationClient
            .authorizationForScopes(['email', 'profile']);
        accessToken = authz?.accessToken;
      } catch (_) {
        // Optional access token; idToken alone authenticates Firebase.
      }

      final credential = GoogleAuthProvider.credential(
        idToken: tokens.idToken,
        accessToken: accessToken,
      );
      final userCred = await _auth.signInWithCredential(credential);
      final user = userCred.user;
      if (user == null) {
        throw const CloudSignInFailure(
          'Could not complete sign-in. Please try again.',
        );
      }
      return AuthAccountInfo(
        uid: user.uid,
        email: user.email ?? account.email,
        displayName: user.displayName ?? account.displayName ?? 'Adventurer',
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const CloudSignInFailure('Sign-in was canceled.');
      }
      throw const CloudSignInFailure(
        'Google sign-in failed. Please check your connection and try again.',
      );
    } on FirebaseAuthException {
      throw const CloudSignInFailure(
        'Authentication could not be verified. Please try again.',
      );
    } on CloudSignInFailure {
      rethrow;
    } catch (_) {
      throw const CloudSignInFailure(
        'Unable to sign in right now. Please check your internet connection.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        await _auth.signOut();
      }
    } catch (_) {}
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
  }

  @override
  Future<Map<String, dynamic>?> fetchUserDoc(String uid) async {
    final snap = await _firestore.collection('users').doc(uid).get();
    return snap.data();
  }

  @override
  Future<void> writeUserDoc(
    String uid,
    Map<String, dynamic> data, {
    bool merge = true,
  }) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .set(data, SetOptions(merge: merge));
  }

  @override
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) => snap.data());
  }

  @override
  Future<void> addSecurityReport(
    String uid,
    Map<String, dynamic> report,
  ) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('security_reports')
        .add(report);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchPublishedTopics() async {
    final snap = await _firestore
        .collection('topics')
        .where('status', isEqualTo: 'published')
        .get();
    return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
  }

  @override
  Stream<List<Map<String, dynamic>>> watchPublishedTopics() {
    return _firestore
        .collection('topics')
        .where('status', isEqualTo: 'published')
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  @override
  Future<bool> hasInternetAccess() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.every((r) => r == ConnectivityResult.none)) {
        return false;
      }
      if (kIsWeb) return true;
      final lookup = await InternetAddress.lookup('firestore.googleapis.com')
          .timeout(const Duration(seconds: 3));
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<bool> get onConnectivityChanged {
    return Connectivity().onConnectivityChanged.asyncMap((results) async {
      if (results.every((r) => r == ConnectivityResult.none)) {
        return false;
      }
      return hasInternetAccess();
    });
  }
}

class _NoopCloudBackend implements CloudBackend {
  @override
  AuthAccountInfo? get currentAuthUser => null;

  @override
  Future<AuthAccountInfo> signInWithGoogle() async {
    return const AuthAccountInfo(
      uid: 'test_user',
      email: 'test@battlelingual.app',
      displayName: 'Test Adventurer',
    );
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<Map<String, dynamic>?> fetchUserDoc(String uid) async => null;

  @override
  Future<void> writeUserDoc(
    String uid,
    Map<String, dynamic> data, {
    bool merge = true,
  }) async {}

  @override
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) =>
      const Stream<Map<String, dynamic>?>.empty();

  @override
  Future<void> addSecurityReport(
    String uid,
    Map<String, dynamic> report,
  ) async {}

  @override
  Future<List<Map<String, dynamic>>> fetchPublishedTopics() async => const [];

  @override
  Stream<List<Map<String, dynamic>>> watchPublishedTopics() =>
      const Stream<List<Map<String, dynamic>>>.empty();

  @override
  Future<bool> hasInternetAccess() async => false;

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}

/// Manages Firebase authentication, Firestore backup/restore/merge, and
/// single-active-device enforcement.
class CloudSyncService {
  static const Duration activeSessionWindow = Duration(minutes: 2);
  static final CloudSyncService instance = CloudSyncService._();

  CloudBackend? _backend;

  CloudSyncService._();

  @visibleForTesting
  void setBackendForTesting(CloudBackend backend) {
    _backend = backend;
  }

  CloudBackend get backend {
    if (_backend != null) return _backend!;
    final isTestBinding =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    _backend = (isTestBinding || Firebase.apps.isEmpty)
        ? _NoopCloudBackend()
        : _FirebaseCloudBackend();
    return _backend!;
  }

  String get currentDeviceName {
    if (kIsWeb) return 'Web Browser';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android Phone';
      case TargetPlatform.iOS:
        return 'iPhone / iPad';
      case TargetPlatform.windows:
        return 'Windows PC';
      case TargetPlatform.macOS:
        return 'Mac';
      case TargetPlatform.linux:
        return 'Linux PC';
      case TargetPlatform.fuchsia:
        return 'Fuchsia Device';
    }
  }

  /// Checks whether another device holds a live heartbeat on `users/{uid}`.
  Future<DeviceConflictInfo?> checkSessionConflict(
    String uid,
    String myDeviceId,
  ) async {
    final doc = await backend.fetchUserDoc(uid);
    if (doc == null) return null;
    final otherId = doc['activeDeviceId'] as String?;
    final heartbeatRaw = doc['sessionHeartbeatAt'] as String?;
    if (otherId == null || otherId.isEmpty || otherId == myDeviceId) {
      return null;
    }
    final heartbeat = heartbeatRaw != null ? DateTime.tryParse(heartbeatRaw)?.toUtc() : null;
    if (heartbeat == null) return null;
    if (DateTime.now().toUtc().difference(heartbeat) <= activeSessionWindow) {
      return DeviceConflictInfo(
        otherDeviceId: otherId,
        otherDeviceName: (doc['activeDeviceName'] as String?) ?? 'Another device',
        lastSeenAt: heartbeat,
      );
    }
    return null;
  }

  Future<void> claimSessionLock({
    required String uid,
    required String deviceId,
    required String sessionToken,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await backend.writeUserDoc(uid, {
      'uid': uid,
      'activeDeviceId': deviceId,
      'activeDeviceName': currentDeviceName,
      'activeSessionToken': sessionToken,
      'sessionHeartbeatAt': nowIso,
    });
  }

  Future<void> sendHeartbeat({
    required String uid,
    required String deviceId,
    required String sessionToken,
  }) async {
    await backend.writeUserDoc(uid, {
      'activeDeviceId': deviceId,
      'activeDeviceName': currentDeviceName,
      'activeSessionToken': sessionToken,
      'sessionHeartbeatAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> releaseSessionLock({
    required String uid,
    required String deviceId,
  }) async {
    try {
      final doc = await backend.fetchUserDoc(uid);
      if (doc != null && doc['activeDeviceId'] == deviceId) {
        await backend.writeUserDoc(uid, {
          'activeDeviceId': null,
          'activeDeviceName': null,
          'activeSessionToken': null,
          'sessionHeartbeatAt': null,
        });
      }
    } catch (_) {}
  }

  /// Serializes a full local SQLite snapshot to Firestore payload.
  Map<String, dynamic> snapshotToCloudMap(
    AccountSnapshot snapshot, {
    required String deviceId,
    required String sessionToken,
  }) {
    final p = snapshot.profile;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return {
      'uid': p.uid,
      'email': p.email,
      'username': p.username,
      'avatarBase64': p.avatarBase64,
      'coins': p.coins,
      'gems': p.gems,
      'exp': p.exp,
      'level': p.level,
      'equippedHeroId': p.equippedHeroId,
      'onboardingClaimed': p.onboardingClaimed,
      'tutorialCompleted': p.tutorialCompleted,
      'termsAccepted': p.termsAccepted,
      'termsAcceptedAt': p.termsAcceptedAt?.toIso8601String(),
      'autoSyncEnabled': p.autoSyncEnabled,
      'battlesWon': p.battlesWon,
      'totalMonstersDefeated': p.totalMonstersDefeated,
      'totalCorrectWords': p.totalCorrectWords,
      'bestStreak': p.bestStreak,
      'heroes': {
        for (final h in snapshot.heroes)
          h.heroId: {
            'isUnlocked': h.isUnlocked,
            'level': h.level,
            'updatedAt': h.updatedAt.toIso8601String(),
          },
      },
      'achievements': {
        for (final a in snapshot.achievements)
          a.achievementId: {
            'currentProgress': a.currentProgress,
            'isClaimed': a.isClaimed,
            'updatedAt': a.updatedAt.toIso8601String(),
          },
      },
      'battleReports': snapshot.battleReports
          .take(80)
          .map((r) => {
                'mapId': r.mapId,
                'mapName': r.mapName,
                'topicId': r.topicId,
                'topicLabel': r.topicLabel,
                'heroId': r.heroId,
                'isVictory': r.isVictory,
                'monstersDefeated': r.monstersDefeated,
                'totalMonsters': r.totalMonsters,
                'correctAnswers': r.correctAnswers,
                'wrongAnswers': r.wrongAnswers,
                'coinsEarned': r.coinsEarned,
                'gemsEarned': r.gemsEarned,
                'expEarned': r.expEarned,
                'createdAt': r.createdAt.toIso8601String(),
              })
          .toList(),
      'recentLogs': snapshot.recentLogs
          .take(25)
          .map((l) => {
                'eventType': l.eventType,
                'title': l.title,
                'details': l.details,
                'deviceId': l.deviceId,
                'status': l.status,
                'createdAt': l.createdAt.toIso8601String(),
              })
          .toList(),
      'activeDeviceId': deviceId,
      'activeDeviceName': currentDeviceName,
      'activeSessionToken': sessionToken,
      'sessionHeartbeatAt': nowIso,
      'lastBackupAt': nowIso,
      'updatedAt': p.updatedAt.toIso8601String(),
    };
  }

  /// Parses a Firestore `users/{uid}` document into an [AccountSnapshot].
  AccountSnapshot? cloudMapToSnapshot(
    Map<String, dynamic> doc, {
    required AccountSnapshot localFallback,
  }) {
    final uid = (doc['uid'] as String?) ?? localFallback.profile.uid;
    final now = DateTime.now().toUtc();

    final localProfile = localFallback.profile;
    final cloudUpdated =
        DateTime.tryParse((doc['updatedAt'] as String?) ?? '')?.toUtc() ?? now;

    final profile = PlayerProfile(
      uid: uid,
      email: (doc['email'] as String?) ?? localProfile.email,
      username: (doc['username'] as String?) ?? localProfile.username,
      avatarPath: localProfile.avatarPath,
      avatarBase64: (doc['avatarBase64'] as String?) ?? localProfile.avatarBase64,
      coins: _asInt(doc['coins'], localProfile.coins),
      gems: _asInt(doc['gems'], localProfile.gems),
      exp: _asInt(doc['exp'], localProfile.exp),
      level: _asInt(doc['level'], localProfile.level).clamp(1, 999),
      equippedHeroId:
          (doc['equippedHeroId'] as String?) ?? localProfile.equippedHeroId,
      onboardingClaimed: _asBool(
        doc['onboardingClaimed'],
        localProfile.onboardingClaimed,
      ),
      tutorialCompleted: _asBool(
        doc['tutorialCompleted'],
        localProfile.tutorialCompleted,
      ),
      termsAccepted: _asBool(doc['termsAccepted'], localProfile.termsAccepted),
      termsAcceptedAt: DateTime.tryParse(
                (doc['termsAcceptedAt'] as String?) ?? '',
              )?.toUtc() ??
          localProfile.termsAcceptedAt,
      autoSyncEnabled:
          _asBool(doc['autoSyncEnabled'], localProfile.autoSyncEnabled),
      activeDeviceId: localProfile.activeDeviceId,
      activeSessionToken: localProfile.activeSessionToken,
      lastBackupAt: DateTime.tryParse(
                (doc['lastBackupAt'] as String?) ?? '',
              )?.toUtc() ??
          localProfile.lastBackupAt,
      lastRestoreAt: now,
      battlesWon: _asInt(doc['battlesWon'], localProfile.battlesWon),
      totalMonstersDefeated: _asInt(
        doc['totalMonstersDefeated'],
        localProfile.totalMonstersDefeated,
      ),
      totalCorrectWords:
          _asInt(doc['totalCorrectWords'], localProfile.totalCorrectWords),
      bestStreak: _asInt(doc['bestStreak'], localProfile.bestStreak),
      pendingCoinsDelta: 0,
      pendingGemsDelta: 0,
      pendingExpDelta: 0,
      updatedAt: cloudUpdated,
    );

    final rawHeroes = _asMap(doc['heroes']);
    final heroes = localFallback.heroes.map((localHero) {
      final entry = _asMap(rawHeroes[localHero.heroId]);
      if (entry.isEmpty) return localHero;
      return HeroProgressRecord(
        uid: uid,
        heroId: localHero.heroId,
        isUnlocked: _asBool(entry['isUnlocked'], localHero.isUnlocked),
        level: _asInt(entry['level'], localHero.level).clamp(1, 10),
        updatedAt: DateTime.tryParse(
                  (entry['updatedAt'] as String?) ?? '',
                )?.toUtc() ??
            cloudUpdated,
      );
    }).toList();

    final rawAch = _asMap(doc['achievements']);
    final achievements = localFallback.achievements.map((localAch) {
      final entry = _asMap(rawAch[localAch.achievementId]);
      if (entry.isEmpty) return localAch;
      return AchievementProgressRecord(
        uid: uid,
        achievementId: localAch.achievementId,
        currentProgress:
            _asInt(entry['currentProgress'], localAch.currentProgress),
        isClaimed: _asBool(entry['isClaimed'], localAch.isClaimed),
        updatedAt: DateTime.tryParse(
                  (entry['updatedAt'] as String?) ?? '',
                )?.toUtc() ??
            cloudUpdated,
      );
    }).toList();

    final rawReports = (doc['battleReports'] as List?) ?? const [];
    final reports = <BattleReportRecord>[];
    for (final item in rawReports) {
      if (item is! Map) continue;
      final m = item.cast<String, dynamic>();
      reports.add(
        BattleReportRecord(
          uid: uid,
          mapId: (m['mapId'] as String?) ?? '',
          mapName: (m['mapName'] as String?) ?? 'Arena',
          topicId: (m['topicId'] as String?) ?? '',
          topicLabel: (m['topicLabel'] as String?) ?? 'Vocabulary',
          heroId: (m['heroId'] as String?) ?? 'aldric',
          isVictory: _asBool(m['isVictory'], false),
          monstersDefeated: _asInt(m['monstersDefeated'], 0),
          totalMonsters: _asInt(m['totalMonsters'], 5),
          correctAnswers: _asInt(m['correctAnswers'], 0),
          wrongAnswers: _asInt(m['wrongAnswers'], 0),
          coinsEarned: _asInt(m['coinsEarned'], 0),
          gemsEarned: _asInt(m['gemsEarned'], 0),
          expEarned: _asInt(m['expEarned'], 0),
          createdAt: DateTime.tryParse((m['createdAt'] as String?) ?? '')
                  ?.toUtc() ??
              now,
        ),
      );
    }

    return AccountSnapshot(
      profile: profile,
      heroes: heroes,
      achievements: achievements,
      battleReports: reports,
    );
  }

  /// Safely merges local offline progress with cloud snapshot so neither device's
  /// earned progress is lost.
  AccountSnapshot mergeSnapshots({
    required AccountSnapshot local,
    required AccountSnapshot cloud,
  }) {
    final now = DateTime.now().toUtc();
    final lp = local.profile;
    final cp = cloud.profile;

    final cloudMap = {for (final h in cloud.heroes) h.heroId: h};
    final mergedHeroes = local.heroes.map((lh) {
      final ch = cloudMap[lh.heroId];
      if (ch == null) return lh;
      return HeroProgressRecord(
        uid: lp.uid,
        heroId: lh.heroId,
        isUnlocked: lh.isUnlocked || ch.isUnlocked,
        level: lh.level >= ch.level ? lh.level : ch.level,
        updatedAt: lh.updatedAt.isAfter(ch.updatedAt) ? lh.updatedAt : ch.updatedAt,
      );
    }).toList();

    final cloudAchMap = {
      for (final a in cloud.achievements) a.achievementId: a
    };
    final mergedAch = local.achievements.map((la) {
      final ca = cloudAchMap[la.achievementId];
      if (ca == null) return la;
      return AchievementProgressRecord(
        uid: lp.uid,
        achievementId: la.achievementId,
        currentProgress: la.currentProgress >= ca.currentProgress
            ? la.currentProgress
            : ca.currentProgress,
        isClaimed: la.isClaimed || ca.isClaimed,
        updatedAt: la.updatedAt.isAfter(ca.updatedAt) ? la.updatedAt : ca.updatedAt,
      );
    }).toList();

    // Merge currency & EXP preserving offline pending deltas on top of cloud.
    final bool preferCloudOnboarding =
        !lp.onboardingClaimed && cp.onboardingClaimed;
    final int mergedCoins;
    final int mergedGems;
    final int mergedExp;
    final int mergedLevel;
    if (!cp.onboardingClaimed && lp.onboardingClaimed) {
      mergedCoins = lp.coins;
      mergedGems = lp.gems;
      mergedExp = lp.exp;
      mergedLevel = lp.level;
    } else if (preferCloudOnboarding) {
      mergedCoins = cp.coins;
      mergedGems = cp.gems;
      mergedExp = cp.exp;
      mergedLevel = cp.level;
    } else if (lp.pendingCoinsDelta != 0 ||
        lp.pendingGemsDelta != 0 ||
        lp.pendingExpDelta != 0) {
      mergedCoins = (cp.coins + lp.pendingCoinsDelta).clamp(0, 999999999);
      mergedGems = (cp.gems + lp.pendingGemsDelta).clamp(0, 999999999);
      final normalized = _normalizeExpAndLevel(
        cp.level,
        (cp.exp + lp.pendingExpDelta).clamp(0, 999999999),
      );
      mergedLevel = normalized.$1;
      mergedExp = normalized.$2;
    } else if (lp.updatedAt.isAfter(cp.updatedAt)) {
      mergedCoins = lp.coins;
      mergedGems = lp.gems;
      mergedExp = lp.exp;
      mergedLevel = lp.level;
    } else {
      mergedCoins = cp.coins;
      mergedGems = cp.gems;
      mergedExp = cp.exp;
      mergedLevel = cp.level;
    }

    final preferLocalMeta = !preferCloudOnboarding &&
        (lp.updatedAt.isAfter(cp.updatedAt) ||
            (!cp.onboardingClaimed && lp.onboardingClaimed));
    final mergedProfile = PlayerProfile(
      uid: lp.uid,
      email: cp.email.isNotEmpty ? cp.email : lp.email,
      username: preferLocalMeta
          ? lp.username
          : (cp.username.isNotEmpty ? cp.username : lp.username),
      avatarPath: lp.avatarPath,
      avatarBase64: preferLocalMeta
          ? (lp.avatarBase64 ?? cp.avatarBase64)
          : (cp.avatarBase64 ?? lp.avatarBase64),
      coins: mergedCoins,
      gems: mergedGems,
      exp: mergedExp,
      level: mergedLevel,
      equippedHeroId: preferLocalMeta ? lp.equippedHeroId : cp.equippedHeroId,
      onboardingClaimed: lp.onboardingClaimed || cp.onboardingClaimed,
      tutorialCompleted: lp.tutorialCompleted || cp.tutorialCompleted,
      termsAccepted: lp.termsAccepted || cp.termsAccepted,
      termsAcceptedAt: lp.termsAcceptedAt ?? cp.termsAcceptedAt,
      autoSyncEnabled: lp.autoSyncEnabled,
      activeDeviceId: lp.activeDeviceId,
      activeSessionToken: lp.activeSessionToken,
      lastBackupAt: now,
      lastRestoreAt: cp.lastRestoreAt ?? lp.lastRestoreAt,
      battlesWon:
          lp.battlesWon >= cp.battlesWon ? lp.battlesWon : cp.battlesWon,
      totalMonstersDefeated: lp.totalMonstersDefeated >= cp.totalMonstersDefeated
          ? lp.totalMonstersDefeated
          : cp.totalMonstersDefeated,
      totalCorrectWords: lp.totalCorrectWords >= cp.totalCorrectWords
          ? lp.totalCorrectWords
          : cp.totalCorrectWords,
      bestStreak:
          lp.bestStreak >= cp.bestStreak ? lp.bestStreak : cp.bestStreak,
      pendingCoinsDelta: 0,
      pendingGemsDelta: 0,
      pendingExpDelta: 0,
      updatedAt: now,
    );

    final dedup = <String, BattleReportRecord>{};
    for (final r in [...local.battleReports, ...cloud.battleReports]) {
      dedup[r.dedupeKey] = r;
    }
    final mergedReports = dedup.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return AccountSnapshot(
      profile: mergedProfile,
      heroes: mergedHeroes,
      achievements: mergedAch,
      battleReports: mergedReports.take(100).toList(),
    );
  }

  (int, int) _normalizeExpAndLevel(int startLevel, int startExp) {
    int level = startLevel < 1 ? 1 : startLevel;
    int exp = startExp < 0 ? 0 : startExp;
    while (exp >= 300 + (level - 1) * 200) {
      exp -= 300 + (level - 1) * 200;
      level++;
    }
    return (level, exp);
  }

  int _asInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }

  bool _asBool(dynamic value, bool fallback) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase().trim();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) return value.cast<String, dynamic>();
    return const {};
  }
}
