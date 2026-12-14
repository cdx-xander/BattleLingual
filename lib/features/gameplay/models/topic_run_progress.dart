import 'dart:convert';

/// Saved mid-adventure progress so a player who exits and re-selects the
/// same topic can resume from their last flag / map or restart from Map 1.
class TopicRunProgress {
  final String topicId;
  final int mapIndex;
  final int reachedFlagIndex;
  final List<String> defeatedMonsterIds;
  final Map<String, int> missedWordCounts;
  final int coinsEarned;
  final int gemsEarned;
  final int expEarned;
  final int correctAnswers;
  final int wrongAnswers;
  final int bestStreak;
  final bool readyForNextMap;

  const TopicRunProgress({
    required this.topicId,
    required this.mapIndex,
    this.reachedFlagIndex = -1,
    this.defeatedMonsterIds = const [],
    this.missedWordCounts = const {},
    this.coinsEarned = 0,
    this.gemsEarned = 0,
    this.expEarned = 0,
    this.correctAnswers = 0,
    this.wrongAnswers = 0,
    this.bestStreak = 0,
    this.readyForNextMap = false,
  });

  bool get hasProgress =>
      mapIndex > 0 ||
      reachedFlagIndex >= 0 ||
      defeatedMonsterIds.isNotEmpty ||
      readyForNextMap;

  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'mapIndex': mapIndex,
        'reachedFlagIndex': reachedFlagIndex,
        'defeatedMonsterIds': defeatedMonsterIds,
        'missedWordCounts': missedWordCounts,
        'coinsEarned': coinsEarned,
        'gemsEarned': gemsEarned,
        'expEarned': expEarned,
        'correctAnswers': correctAnswers,
        'wrongAnswers': wrongAnswers,
        'bestStreak': bestStreak,
        'readyForNextMap': readyForNextMap,
      };

  factory TopicRunProgress.fromJson(Map<String, dynamic> json) {
    final rawDefeated = (json['defeatedMonsterIds'] as List<dynamic>?) ?? const [];
    final rawMissed = (json['missedWordCounts'] as Map<String, dynamic>?) ?? const {};
    return TopicRunProgress(
      topicId: (json['topicId'] ?? '').toString(),
      mapIndex: (json['mapIndex'] as num?)?.toInt() ?? 0,
      reachedFlagIndex: (json['reachedFlagIndex'] as num?)?.toInt() ?? -1,
      defeatedMonsterIds: rawDefeated.map((e) => e.toString()).toList(),
      missedWordCounts: {
        for (final entry in rawMissed.entries)
          entry.key: (entry.value as num?)?.toInt() ?? 1,
      },
      coinsEarned: (json['coinsEarned'] as num?)?.toInt() ?? 0,
      gemsEarned: (json['gemsEarned'] as num?)?.toInt() ?? 0,
      expEarned: (json['expEarned'] as num?)?.toInt() ?? 0,
      correctAnswers: (json['correctAnswers'] as num?)?.toInt() ?? 0,
      wrongAnswers: (json['wrongAnswers'] as num?)?.toInt() ?? 0,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      readyForNextMap: json['readyForNextMap'] == true,
    );
  }

  static TopicRunProgress? tryDecode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> && decoded['topicId'] != null) {
        return TopicRunProgress.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupt session blobs cleanly.
    }
    return null;
  }
}
