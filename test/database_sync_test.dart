import 'dart:async';

import 'package:battlelingual/core/components/topic_icon_badge.dart';
import 'package:battlelingual/core/database/app_database.dart';
import 'package:battlelingual/core/services/cloud_sync_service.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/authentication/screens/sign_in_screen.dart';
import 'package:battlelingual/features/gameplay/controller/gameplay_controller.dart';
import 'package:battlelingual/features/gameplay/screens/topic_selection_screen.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/screens/library_screen.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
import 'package:battlelingual/features/shop/models/hero_shop_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeCloudBackend implements CloudBackend {
  AuthAccountInfo? authUser;
  final Map<String, Map<String, dynamic>> docs = {};
  final List<Map<String, dynamic>> publishedTopics = [];
  final List<Map<String, dynamic>> securityReports = [];
  final StreamController<bool> connectivityCtrl =
      StreamController<bool>.broadcast();
  final Map<String, StreamController<Map<String, dynamic>?>> docWatchers = {};
  final StreamController<List<Map<String, dynamic>>> topicsWatchCtrl =
      StreamController<List<Map<String, dynamic>>>.broadcast();
  bool online = true;

  @override
  AuthAccountInfo? get currentAuthUser => authUser;

  @override
  Future<AuthAccountInfo> signInWithGoogle() async {
    final user =
        authUser ??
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
  Future<List<Map<String, dynamic>>> fetchPublishedTopics() async =>
      List<Map<String, dynamic>>.from(publishedTopics);

  @override
  Stream<List<Map<String, dynamic>>> watchPublishedTopics() =>
      topicsWatchCtrl.stream;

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

  void emitLivePublishedTopics(List<Map<String, dynamic>> topics) {
    publishedTopics
      ..clear()
      ..addAll(topics);
    topicsWatchCtrl.add(topics);
  }

  void dispose() {
    connectivityCtrl.close();
    topicsWatchCtrl.close();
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
    test(
      'shop hero lore replaces skills with non-empty background stories',
      () {
        for (final hero in defaultHeroShopItems) {
          expect(hero.loreTitle.trim(), isNotEmpty);
          expect(hero.backgroundHistory.trim(), isNotEmpty);
        }
      },
    );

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

      // Initial collection achievements reflect 1 unlocked hero (Aldric)
      final recruiter = gs.achievements.firstWhere(
        (a) => a.id == 'hero_recruiter',
      );
      expect(recruiter.currentProgress, 1);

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
      expect(claim1.success, isTrue, reason: claim1.message);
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

      // Backup state before simulating Device B login
      await gs.backupNow();
      expect(
        cloudBackend
            .docs['uid_alice']!['achievements']['first_blood']['isClaimed'],
        isTrue,
      );

      // Simulate Device B fresh phone signing into same account -> claimed achievement persists!
      await AppDatabase.instance.resetForTesting(path: inMemoryDatabasePath);
      await GameStateService.instance.resetForTesting();
      final gsDeviceB = GameStateService.instance;
      await gsDeviceB.initialize();
      await gsDeviceB.signInWithGoogle(
        termsAccepted: true,
        forceTakeOver: true,
      );
      final firstBloodOnDeviceB = gsDeviceB.achievements.firstWhere(
        (a) => a.id == 'first_blood',
      );
      expect(firstBloodOnDeviceB.isClaimed, isTrue);
      expect(firstBloodOnDeviceB.currentProgress, 1);

      // Real-time mid-battle progress increments achievement % before battle ends
      final word = gsDeviceB.wordsForCategory(LibraryCategory.greetings).first;
      await gsDeviceB.recordInBattleAnswer(
        word: word,
        isCorrect: true,
        currentStreak: 1,
        defeatedMonster: true,
      );
      final apprentice = gsDeviceB.achievements.firstWhere(
        (a) => a.id == 'word_apprentice',
      );
      expect(apprentice.currentProgress, 11);
    });

    test('downloads versioned cloud topics, auto-adds live staff words, and schedules missed words', () async {
      final gs = GameStateService.instance;
      await gs.initialize();

      cloudBackend.publishedTopics.add({
        'id': 'greetings',
        'language': 'es',
        'label': 'Greetings',
        'spanishTitle': 'Saludos',
        'version': 5,
        'status': 'published',
        'words': [
          {
            'id': 'cloud_greet_1',
            'spanish': '¿Cómo estás?',
            'english': 'How are you?',
            'phonetic': 'KOH-moh ehs-TAHS',
            'partOfSpeech': 'Greeting',
            'exampleSpanish': '¡Hola! ¿Cómo estás?',
            'exampleEnglish': 'Hello! How are you?',
            'deeplVerified': true,
            'status': 'approved',
          },
          {
            'id': 'cloud_greet_2',
            'spanish': 'Mucho gusto',
            'english': 'Nice to meet you',
            'phonetic': 'MOO-choh GOOS-toh',
            'partOfSpeech': 'Greeting',
            'exampleSpanish': 'Mucho gusto, amigo.',
            'exampleEnglish': 'Nice to meet you, friend.',
            'deeplVerified': true,
            'status': 'approved',
          },
        ],
      });

      final syncReport = await gs.syncVocabularyFromCloud();
      expect(syncReport.downloadedWords, greaterThanOrEqualTo(2));

      final words = gs.wordsForCategory(LibraryCategory.greetings);
      expect(words.any((w) => w.spanish == '¿Cómo estás?'), isTrue);

      // Live Firestore push while player is online auto-adds staff's new word
      cloudBackend.emitLivePublishedTopics([
        {
          'id': 'greetings',
          'language': 'es',
          'label': 'Greetings',
          'spanishTitle': 'Saludos',
          'version': 6,
          'status': 'published',
          'words': [
            {
              'id': 'cloud_greet_live',
              'spanish': 'Bienvenido',
              'english': 'Welcome',
              'phonetic': 'bee-ehn-veh-NEE-doh',
              'partOfSpeech': 'Greeting',
              'exampleSpanish': '¡Bienvenido a nuestra clase!',
              'exampleEnglish': 'Welcome to our class!',
              'deeplVerified': true,
              'status': 'approved',
            },
            {
              'id': 'cloud_greet_2',
              'spanish': 'Mucho gusto',
              'english': 'Nice to meet you',
              'phonetic': 'MOO-choh GOOS-toh',
              'partOfSpeech': 'Greeting',
              'exampleSpanish': 'Mucho gusto, amigo.',
              'exampleEnglish': 'Nice to meet you, friend.',
              'deeplVerified': true,
              'status': 'approved',
            },
          ],
        },
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(gs.libraryWords.any((w) => w.spanish == 'Bienvenido'), isTrue);

      // Missing a word marks it due first for spaced review on next round
      final missedWord = gs
          .wordsForCategory(LibraryCategory.greetings)
          .firstWhere((w) => w.spanish == 'Mucho gusto');
      await gs.recordInBattleAnswer(word: missedWord, isCorrect: false);
      final reordered = gs.wordsForCategory(LibraryCategory.greetings);
      expect(reordered.first.spanish, 'Mucho gusto');
    });

    testWidgets('syncs newly published admin topic with optional icon image and common fallback icon', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const tinyPngDataUri =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

      final gs = GameStateService.instance;
      await tester.runAsync(() async {
        await gs.initialize();
        cloudBackend.publishedTopics.add({
          'id': 'food_and_drinks',
          'language': 'es',
          'label': 'Comida y Bebidas',
          'spanishTitle': 'Comida y Bebidas',
          'iconImage': '',
          'version': 2,
          'status': 'published',
          'words': [
            {
              'id': 'fd_1',
              'spanish': 'Pan',
              'english': 'Bread',
              'phonetic': 'pahn',
              'partOfSpeech': 'Noun',
              'exampleSpanish': 'Todos los días desayuno pan.',
              'exampleEnglish': 'I eat bread for breakfast every day.',
              'deeplVerified': true,
              'status': 'approved',
            },
            {
              'id': 'fd_2',
              'spanish': 'Agua',
              'english': 'Water',
              'phonetic': 'AH-gwah',
              'partOfSpeech': 'Noun',
              'exampleSpanish': 'Por favor, tómate un vaso de agua.',
              'exampleEnglish': 'Please drink a glass of water.',
              'deeplVerified': true,
              'status': 'approved',
            },
            {
              'id': 'fd_3',
              'spanish': 'Leche',
              'english': 'Milk',
              'phonetic': 'LEH-cheh',
              'partOfSpeech': 'Noun',
              'exampleSpanish': 'A ella le gusta la leche fría con galletas.',
              'exampleEnglish': 'She likes cold milk with cookies.',
              'deeplVerified': true,
              'status': 'approved',
            },
            {
              'id': 'fd_4',
              'spanish': 'Café',
              'english': 'Coffee',
              'phonetic': 'kah-FEH',
              'partOfSpeech': 'Noun',
              'exampleSpanish': 'Mi padre toma café caliente por la mañana.',
              'exampleEnglish': 'My father drinks hot coffee in the morning.',
              'deeplVerified': true,
              'status': 'approved',
            },
          ],
        });
        await gs.syncVocabularyFromCloud();
      });

      // Topic appears dynamically without polluting Greetings
      expect(
        gs.availableTopics.any((t) => t.id == 'food_and_drinks'),
        isTrue,
      );
      expect(
        gs.wordsForTopic('food_and_drinks').map((w) => w.spanish),
        containsAll(['Pan', 'Agua', 'Leche', 'Café']),
      );
      expect(
        gs.wordsForCategory(LibraryCategory.greetings).any((w) => w.spanish == 'Pan'),
        isFalse,
      );
      expect(gs.topicById('food_and_drinks').iconImage, isEmpty);

      // Dynamic topic can start a playable battle in GameplayController
      final battleCtrl = GameplayController(
        hero: defaultLobbyHeroes.first,
        topicId: 'food_and_drinks',
      );
      await tester.runAsync(() => battleCtrl.startBattle());
      expect(battleCtrl.loadError, isNull);
      expect(battleCtrl.resolvedTopic.id, 'food_and_drinks');
      expect(battleCtrl.resolvedTopic.label, 'Comida y Bebidas');
      expect(battleCtrl.monsters.length, 12);
      expect(
        battleCtrl.monsters.first.currentWord.effectiveTopicId,
        'food_and_drinks',
      );
      expect(battleCtrl.monsters.first.options.length, 4);
      battleCtrl.dispose();

      // TopicSelectionScreen renders Comida y Bebidas with fallback common icon when unset
      await tester.pumpWidget(MaterialApp(home: TopicSelectionScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Comida y Bebidas'), findsWidgets);
      expect(find.byIcon(LibraryTopic.defaultFallbackIcon), findsOneWidget);

      // Admin later uploads a small custom icon image -> live stream updates mobile badge
      await tester.runAsync(() async {
        cloudBackend.emitLivePublishedTopics([
          {
            'id': 'food_and_drinks',
            'language': 'es',
            'label': 'Comida y Bebidas',
            'spanishTitle': 'Comida y Bebidas',
            'iconImage': tinyPngDataUri,
            'version': 3,
            'status': 'published',
            'words': [
              {
                'id': 'fd_1',
                'spanish': 'Pan',
                'english': 'Bread',
                'phonetic': 'pahn',
                'partOfSpeech': 'Noun',
                'exampleSpanish': 'Todos los días desayuno pan.',
                'exampleEnglish': 'I eat bread for breakfast every day.',
                'deeplVerified': true,
                'status': 'approved',
              },
              {
                'id': 'fd_2',
                'spanish': 'Agua',
                'english': 'Water',
                'phonetic': 'AH-gwah',
                'partOfSpeech': 'Noun',
                'exampleSpanish': 'Por favor, tómate un vaso de agua.',
                'exampleEnglish': 'Please drink a glass of water.',
                'deeplVerified': true,
                'status': 'approved',
              },
            ],
          },
        ]);
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pump(const Duration(milliseconds: 100));

      expect(gs.topicById('food_and_drinks').iconImage, tinyPngDataUri);
      expect(find.byIcon(LibraryTopic.defaultFallbackIcon), findsNothing);
      final badgeWidget = tester.widget<TopicIconBadge>(
        find.byWidgetPredicate(
          (w) => w is TopicIconBadge && w.topic.id == 'food_and_drinks',
        ),
      );
      expect(badgeWidget.topic.iconImage, tinyPngDataUri);

      // LibraryScreen displays the new topic too (word appears in both list card & detail panel)
      await tester.pumpWidget(
        const MaterialApp(home: LibraryScreen(initialTopicId: 'food_and_drinks')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Pan'), findsWidgets);
      expect(find.text('Bread'), findsWidgets);
      expect(find.text('Agua'), findsOneWidget);
      expect(find.text('COMIDA Y BEBIDAS'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Comida y Bebidas'), findsWidgets);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is TopicIconBadge &&
              w.topic.id == 'food_and_drinks' &&
              w.topic.iconImage == tinyPngDataUri,
        ),
        findsWidgets,
      );

      // Moving the custom topic back to Draft in admin hides it cleanly
      await tester.runAsync(() async {
        cloudBackend.emitLivePublishedTopics([
          {
            'id': 'greetings',
            'language': 'es',
            'label': 'Greetings',
            'spanishTitle': 'Saludos',
            'iconImage': '',
            'version': 7,
            'status': 'published',
            'words': const [],
          },
        ]);
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      expect(
        gs.availableTopics.any((t) => t.id == 'food_and_drinks'),
        isFalse,
      );
    });

    test('prevents simultaneous 2-device play and merges offline progress with cloud', () async {
      final gs = GameStateService.instance;
      await gs.initialize();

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

      final conflictOutcome = await gs.signInWithGoogle(termsAccepted: true);
      expect(conflictOutcome.success, isFalse);
      expect(conflictOutcome.conflict, isNotNull);
      expect(conflictOutcome.conflict!.otherDeviceName, 'Pova 7 4G');

      final takeover = await gs.resolvePendingSignInTakeOver();
      expect(takeover.success, isTrue, reason: takeover.errorMessage);
      expect(gs.coins, 800);
      expect(gs.gems, 250);
      expect(gs.onboardingClaimed, isTrue);
      expect(cloudBackend.docs['uid_alice']!['activeDeviceId'], gs.deviceId);
      expect(
        gs.activityLogs.any((l) => l.eventType == 'device_transfer'),
        isTrue,
      );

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

      cloudBackend.online = true;
      final backup = await gs.backupNow();
      expect(backup.success, isTrue);
      expect(cloudBackend.docs['uid_alice']!['coins'], 1100);
      expect(gs.lastBackupAt, isNotNull);

      cloudBackend.emitRemoteDeviceTakeover(
        'uid_alice',
        'third_device_id',
        'Pixel 9',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(gs.activeConflictDeviceName, 'Pixel 9');
    });

    testWidgets(
      'Lobby shows first-enter gift modal, beginner guide, and clickable profile hub',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final gs = GameStateService.instance;
        await tester.runAsync(() async {
          await gs.initialize();
          await gs.signInWithGoogle(termsAccepted: true);
        });

        await tester.pumpWidget(const MaterialApp(home: LobbyScreen()));
        await tester.pump(const Duration(milliseconds: 200));

        // First-enter onboarding modal appears immediately
        expect(find.text('Welcome to BattleLingual!'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Nova');
        await tester.ensureVisible(find.text('Claim 500 Coins & 100 Gems'));
        await tester.runAsync(() async {
          await tester.tap(find.text('Claim 500 Coins & 100 Gems'));
          await tester.pump(const Duration(milliseconds: 200));
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));

        // Beginner tutorial automatically follows for brand-new players
        expect(find.text('Your Profile & Cloud Save'), findsOneWidget);
        await tester.runAsync(() async {
          await tester.tap(find.text('Skip'));
          await tester.pump(const Duration(milliseconds: 200));
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pump(const Duration(milliseconds: 200));

        expect(gs.username, 'Nova');
        expect(gs.coins, 500);
        expect(gs.gems, 100);
        expect(find.text('500'), findsOneWidget);
        expect(find.text('100'), findsOneWidget);

        // Click user profile -> opens Player Profile & Cloud Backup modal
        await tester.tap(find.text('Nova'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Player Profile & Cloud Backup'), findsOneWidget);
        expect(
          find.text('Auto-sync when internet connection is detected'),
          findsOneWidget,
        );

        // Switch to Backup & Logs tab
        await tester.tap(find.text('Backup & Logs'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Last Cloud Backup'), findsOneWidget);
        expect(find.text('Last Cloud Restore'), findsOneWidget);

        await tester.runAsync(() => gs.resetForTesting());
      },
    );

    testWidgets('SignInScreen blocks sign-in until Terms checkbox is checked', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: SignInScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Continue with Google'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.text(
          'Please accept the Terms & Privacy Policy before signing in.',
        ),
        findsOneWidget,
      );
    });
  });
}
