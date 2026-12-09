import 'dart:async';

import 'package:battlelingual/core/database/app_database.dart';
import 'package:battlelingual/core/services/cloud_sync_service.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/authentication/screens/sign_in_screen.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeCloudBackend implements CloudBackend {
  AuthAccountInfo? authUser;
  final Map<String, Map<String, dynamic>> docs = {};
  final List<Map<String, dynamic>> securityReports = [];
  final StreamController<bool> connectivityCtrl =
      StreamController<bool>.broadcast();
  final Map<String, StreamController<Map<String, dynamic>?>> docWatchers = {};
  bool online = true;

  @override
  AuthAccountInfo? get currentAuthUser => authUser;

  @override
  Future<AuthAccountInfo> signInWithGoogle() async {
    final user = authUser ??
        const AuthAccountInfo(
          uid: 'uid_alice',
          email: 'alice@example.com',
          displayName: 'Alice',
        );
    authUser = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    authUser = null;
  }

  @override
  Future<Map<String, dynamic>?> fetchUserDoc(String uid) async {
    final doc = docs[uid];
    return doc == null ? null : Map<String, dynamic>.from(doc);
  }

  @override
  Future<void> writeUserDoc(
    String uid,
    Map<String, dynamic> data, {
    bool merge = true,
  }) async {
    final next = merge && docs[uid] != null
        ? {...docs[uid]!, ...data}
        : Map<String, dynamic>.from(data);
    docs[uid] = next;
    docWatchers[uid]?.add(Map<String, dynamic>.from(next));
  }

  @override
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) {
    docWatchers.putIfAbsent(
      uid,
      () => StreamController<Map<String, dynamic>?>.broadcast(),
    );
    return docWatchers[uid]!.stream;
  }

  @override
  Future<void> addSecurityReport(
    String uid,
    Map<String, dynamic> report,
  ) async {
    securityReports.add(report);
  }

  @override
  Future<bool> hasInternetAccess() async => online;

  @override
  Stream<bool> get onConnectivityChanged => connectivityCtrl.stream;

  void emitRemoteDeviceTakeover(String uid, String otherDeviceId, String name) {
    final updated = {
      ...(docs[uid] ?? <String, dynamic>{}),
      'activeDeviceId': otherDeviceId,
      'activeDeviceName': name,
      'activeSessionToken': 'remote-token',
      'sessionHeartbeatAt': DateTime.now().toUtc().toIso8601String(),
    };
    docs[uid] = updated;
    docWatchers[uid]?.add(Map<String, dynamic>.from(updated));
  }

  void dispose() {
    connectivityCtrl.close();
    for (final c in docWatchers.values) {
      c.close();
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late _FakeCloudBackend cloudBackend;

  setUp(() async {
    cloudBackend = _FakeCloudBackend();
    CloudSyncService.instance.setBackendForTesting(cloudBackend);
    await AppDatabase.instance.resetForTesting(path: inMemoryDatabasePath);
    await GameStateService.instance.resetForTesting();
  });

  tearDown(() async {
    await GameStateService.instance.resetForTesting();
    cloudBackend.dispose();
  });

  group('SQLite Persistence, Onboarding, Lore, Sync & Device Conflict', () {
    test('shop hero lore replaces skills with non-empty background stories', () {
      for (final hero in defaultHeroShopItems) {
        expect(hero.loreTitle.trim(), isNotEmpty);
        expect(hero.backgroundHistory.trim(), isNotEmpty);
      }
    });

    test('sign-in requires Terms acceptance and onboarding awards 500c + 100g with only Aldric unlocked', () async {
      final gs = GameStateService.instance;
      await gs.initialize();

      // Must reject without Terms
      final blocked = await gs.signInWithGoogle(termsAccepted: false);
      expect(blocked.success, isFalse);
      expect(gs.isSignedIn, isFalse);

      // Valid sign-in initializes 0 coins/gems & Aldric-only unlock
      final ok = await gs.signInWithGoogle(termsAccepted: true);
      expect(ok.success, isTrue);
      expect(gs.isSignedIn, isTrue);
      expect(gs.onboardingClaimed, isFalse);
      expect(gs.coins, 0);
      expect(gs.gems, 0);
      expect(gs.isHeroUnlocked('aldric'), isTrue);
      expect(gs.isHeroUnlocked('raven'), isFalse);
      expect(gs.isHeroUnlocked('ryo'), isFalse);

      // Name validation
      final invalidNameErr = await gs.claimOnboardingGift(' ');
      expect(invalidNameErr, isNotNull);

      final claimErr = await gs.claimOnboardingGift('Xander');
      expect(claimErr, isNull);
      expect(gs.onboardingClaimed, isTrue);
      expect(gs.username, 'Xander');
      expect(gs.coins, 500);
      expect(gs.gems, 100);
      expect(gs.isHeroUnlocked('aldric'), isTrue);
      expect(gs.isHeroUnlocked('raven'), isFalse);
      expect(gs.isHeroUnlocked('ryo'), isFalse);
    });

    test('battles, achievements, reports CRUD, shop unlocks, and upgrades persist in SQLite', () async {
      final gs = GameStateService.instance;
      await gs.initialize();
      await gs.signInWithGoogle(termsAccepted: true);
      await gs.claimOnboardingGift('PlayerOne');

      // Cannot buy Raven with only 100 starter gems
      final failBuy = await gs.unlockHero('raven');
      expect(failBuy.success, isFalse);

      // Record battle win & earn coins + gems + EXP
      await gs.recordBattleOutcome(
        mapId: 'desert',
        mapName: 'Desert Citadel',
        topicId: 'greetings',
        topicLabel: 'Greetings',
        heroId: 'aldric',
        isVictory: true,
        monstersDefeated: 5,
        totalMonsters: 5,
        correctAnswers: 10,
        wrongAnswers: 1,
        maxStreak: 6,
        coinsEarned: 500,
        gemsEarned: 1200,
        expEarned: 150,
      );

      expect(gs.coins, 1000);
      expect(gs.gems, 1300);
      expect(gs.battleReports.length, 1);
      expect(gs.battleReports.first.mapName, 'Desert Citadel');

      // Unlock Raven with 1200 gems -> leaves 100 gems
      final bought = await gs.unlockHero('raven');
      expect(bought.success, isTrue);
      expect(gs.gems, 100);
      expect(gs.isHeroUnlocked('raven'), isTrue);

      // Upgrade Aldric Lv1 -> Lv2 (250 coins)
      final upgraded = await gs.upgradeHero('aldric');
      expect(upgraded.success, isTrue);
      expect(gs.getHeroLevel('aldric'), 2);
      expect(gs.coins, 750);

      // Claim first_blood achievement (+500 coins) & guard duplicate claim
      final claim1 = await gs.claimAchievement('first_blood');
      expect(claim1.success, isTrue);
      expect(gs.coins, 1250);
      final claimDup = await gs.claimAchievement('first_blood');
      expect(claimDup.success, isFalse);

      // Filter and delete battle report
      final found = await gs.queryBattleReports(
        searchQuery: 'Desert',
        victoryFilter: true,
      );
      expect(found.length, 1);
      await gs.deleteBattleReport(found.first.id!);
      expect(gs.battleReports, isEmpty);
    });

    test('prevents simultaneous 2-device play and merges offline progress with cloud', () async {
      final gs = GameStateService.instance;
      await gs.initialize();

      // Simulate Device B currently holding live session lock on Firestore
      cloudBackend.docs['uid_alice'] = {
        'uid': 'uid_alice',
        'email': 'alice@example.com',
        'username': 'AliceCloud',
        'coins': 800,
        'gems': 250,
        'exp': 40,
        'level': 2,
        'equippedHeroId': 'aldric',
        'onboardingClaimed': true,
        'termsAccepted': true,
        'activeDeviceId': 'other_phone_id',
        'activeDeviceName': 'Pova 7 4G',
        'sessionHeartbeatAt': DateTime.now().toUtc().toIso8601String(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      };

      // Signing in from current device detects 2-device conflict
      final conflictOutcome = await gs.signInWithGoogle(termsAccepted: true);
      expect(conflictOutcome.success, isFalse);
      expect(conflictOutcome.conflict, isNotNull);
      expect(conflictOutcome.conflict!.otherDeviceName, 'Pova 7 4G');

      // Taking over session merges cloud data and grabs lock
      final takeover = await gs.resolvePendingSignInTakeOver();
      expect(takeover.success, isTrue);
      expect(gs.coins, 800);
      expect(gs.gems, 250);
      expect(gs.onboardingClaimed, isTrue);
      expect(cloudBackend.docs['uid_alice']!['activeDeviceId'], gs.deviceId);

      // Offline play while internet disconnects -> earns +300 coins
      cloudBackend.online = false;
      cloudBackend.connectivityCtrl.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await gs.recordBattleOutcome(
        mapId: 'ice',
        mapName: 'Frost Hollow',
        topicId: 'numbers',
        topicLabel: 'Numbers',
        heroId: 'aldric',
        isVictory: true,
        monstersDefeated: 5,
        totalMonsters: 5,
        correctAnswers: 8,
        wrongAnswers: 0,
        maxStreak: 8,
        coinsEarned: 300,
        gemsEarned: 15,
        expEarned: 50,
      );
      expect(gs.coins, 1100);

      // Restore internet -> manual/auto backup syncs merged totals cleanly
      cloudBackend.online = true;
      final backup = await gs.backupNow();
      expect(backup.success, isTrue);
      expect(cloudBackend.docs['uid_alice']!['coins'], 1100);
      expect(gs.lastBackupAt, isNotNull);

      // Simulate another device stealing session lock in real time
      cloudBackend.emitRemoteDeviceTakeover(
        'uid_alice',
        'third_device_id',
        'Pixel 9',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(gs.activeConflictDeviceName, 'Pixel 9');
    });

    testWidgets('Lobby shows first-enter gift modal then clickable profile hub', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final gs = GameStateService.instance;
      await gs.initialize();
      await gs.signInWithGoogle(termsAccepted: true);

      await tester.pumpWidget(
        const MaterialApp(home: LobbyScreen()),
      );
      await tester.pumpAndSettle();

      // First-enter onboarding modal appears immediately
      expect(find.text('Welcome to BattleLingual!'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Nova');
      await tester.tap(find.text('Claim 500 Coins & 100 Gems'));
      await tester.pumpAndSettle();

      expect(gs.username, 'Nova');
      expect(gs.coins, 500);
      expect(gs.gems, 100);
      expect(find.text('500'), findsOneWidget);
      expect(find.text('100'), findsOneWidget);

      // Click user profile -> opens Profile & Sync Hub modal
      await tester.tap(find.text('Nova'));
      await tester.pumpAndSettle();
      expect(find.text('Adventurer Profile & Sync Hub'), findsOneWidget);
      expect(
        find.text('Auto-sync when internet connection is detected'),
        findsOneWidget,
      );

      // Switch to Backup & Logs tab
      await tester.tap(find.text('Backup & Logs'));
      await tester.pumpAndSettle();
      expect(find.text('Last Cloud Backup'), findsOneWidget);
      expect(find.text('Last Cloud Restore'), findsOneWidget);
    });

    testWidgets('SignInScreen blocks sign-in until Terms checkbox is checked', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: SignInScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Please accept the Terms & Privacy Policy before signing in.',
        ),
        findsOneWidget,
      );
    });
  });
}
