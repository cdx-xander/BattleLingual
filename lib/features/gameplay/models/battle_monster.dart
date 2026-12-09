import 'package:battlelingual/features/library/models/library_word_item.dart';

/// Active monster standing on the map path with a Spanish word challenge & HP bar.
class BattleMonster {
  final String id;
  final String name;
  final String standSheetPath;
  final String defeatedSheetPath;
  final bool isBoss;
  final int pathIndex;
  final double worldX;
  final double worldY;
  final double maxHp;
  double currentHp;
  double defeatAnimElapsed;
  LibraryWordItem currentWord;
  List<String> options;

  BattleMonster({
    required this.id,
    required this.name,
    required this.standSheetPath,
    required this.defeatedSheetPath,
    required this.isBoss,
    required this.pathIndex,
    required this.worldX,
    required this.worldY,
    required this.maxHp,
    required this.currentWord,
    required this.options,
  })  : currentHp = maxHp,
        defeatAnimElapsed = 0.0;

  bool get isAlive => currentHp > 0;

  int get defeatedFrame => (defeatAnimElapsed / 0.075).floor().clamp(0, 15);
}
