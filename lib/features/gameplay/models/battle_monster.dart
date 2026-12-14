import 'package:battlelingual/features/library/models/library_word_item.dart';

/// How a monster tests the player's Spanish vocabulary.
enum MonsterChallengeMode {
  spanishToEnglish,
  englishToSpanish,
  listening,
}

extension MonsterChallengeModeInfo on MonsterChallengeMode {
  String get chipLabel {
    switch (this) {
      case MonsterChallengeMode.spanishToEnglish:
        return 'ES → EN';
      case MonsterChallengeMode.englishToSpanish:
        return 'EN → ES';
      case MonsterChallengeMode.listening:
        return 'LISTEN';
    }
  }
}

/// Summary of one vocabulary word practiced during a battle stage.
class PracticedWordSummary {
  final LibraryWordItem word;
  final int correctCount;
  final int wrongCount;

  const PracticedWordSummary({
    required this.word,
    this.correctCount = 0,
    this.wrongCount = 0,
  });

  bool get hadMistake => wrongCount > 0;

  PracticedWordSummary increment({required bool isCorrect}) {
    return PracticedWordSummary(
      word: word,
      correctCount: correctCount + (isCorrect ? 1 : 0),
      wrongCount: wrongCount + (isCorrect ? 0 : 1),
    );
  }
}

/// Checkpoint flag along the map road saving respawn point & stretch progress.
class BattleCheckpoint {
  final int index;
  final String label;
  final int pathIndex;
  final double worldX;
  final double worldY;
  bool reached;

  BattleCheckpoint({
    required this.index,
    required this.label,
    required this.pathIndex,
    required this.worldX,
    required this.worldY,
    this.reached = false,
  });
}

/// Active monster standing on the map path with a Spanish word challenge & HP bar.
class BattleMonster {
  final String id;
  final String name;
  final String standSheetPath;
  final String defeatedSheetPath;
  final bool isBoss;
  final MonsterChallengeMode challengeMode;
  final int pathIndex;
  final double worldX;
  final double worldY;
  final double maxHp;

  double currentHp;
  double defeatAnimElapsed;
  LibraryWordItem currentWord;
  List<String> options;
  bool hasMissedCurrentWord;

  BattleMonster({
    required this.id,
    required this.name,
    required this.standSheetPath,
    required this.defeatedSheetPath,
    required this.isBoss,
    this.challengeMode = MonsterChallengeMode.spanishToEnglish,
    required this.pathIndex,
    required this.worldX,
    required this.worldY,
    required this.maxHp,
    required this.currentWord,
    required this.options,
    this.hasMissedCurrentWord = false,
  })  : currentHp = maxHp,
        defeatAnimElapsed = 0.0;

  bool get isAlive => currentHp > 0;

  int get defeatedFrame => (defeatAnimElapsed / 0.075).floor().clamp(0, 15);

  /// Expected right answer matching [challengeMode].
  String get correctOptionText =>
      challengeMode == MonsterChallengeMode.englishToSpanish
          ? currentWord.spanish
          : currentWord.english;

  String get promptPrefix {
    switch (challengeMode) {
      case MonsterChallengeMode.spanishToEnglish:
        return 'Translate: ';
      case MonsterChallengeMode.englishToSpanish:
        return 'In Spanish: ';
      case MonsterChallengeMode.listening:
        return 'Listen & match';
    }
  }

  /// Target word text shown inside the quiz prompt (hidden in Listening until a miss).
  String get promptWord {
    switch (challengeMode) {
      case MonsterChallengeMode.spanishToEnglish:
        return currentWord.spanish;
      case MonsterChallengeMode.englishToSpanish:
        return currentWord.english;
      case MonsterChallengeMode.listening:
        return hasMissedCurrentWord ? currentWord.spanish : '';
    }
  }

  /// Compact badge label drawn above the monster sprite while visible on screen.
  String get worldBadgeLabel {
    switch (challengeMode) {
      case MonsterChallengeMode.spanishToEnglish:
        return currentWord.spanish;
      case MonsterChallengeMode.englishToSpanish:
        return currentWord.english;
      case MonsterChallengeMode.listening:
        return hasMissedCurrentWord ? currentWord.spanish : 'Listen';
    }
  }

  bool get showSpeakerButton =>
      challengeMode != MonsterChallengeMode.englishToSpanish;

  /// Teaching hint shown after a wrong attempt to reinforce learning instead of blind guessing.
  String get hintText {
    final base = '/${currentWord.phonetic}/';
    final ex = currentWord.exampleSpanish.trim();
    if (challengeMode == MonsterChallengeMode.listening) {
      return '${currentWord.spanish} ($base)${ex.isEmpty ? '' : ' • $ex'}';
    }
    if (challengeMode == MonsterChallengeMode.englishToSpanish) {
      return 'Sound clue: $base';
    }
    return ex.isEmpty ? base : '$base • "$ex"';
  }
}
