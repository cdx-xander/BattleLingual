import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';

/// A placed decorative object from a TMX `<objectgroup>` layer.
class TiledMapObject {
  final double x;
  final double y;
  final double width;
  final double height;
  final String imagePath;

  const TiledMapObject({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.imagePath,
  });

  double get bottom => y + height;
}

/// Fully parsed and decoded TMX map ready for viewport-culled canvas rendering.
class LoadedBattleMap {
  final BattleMapConfig config;
  final int width;
  final int height;
  final int tileWidth;
  final int tileHeight;
  final int groundFirstGid;
  final int groundColumns;
  final Int32List groundTiles;
  final ui.Image groundSheet;
  final List<TiledMapObject> objects;
  final Map<String, ui.Image> objectImages;
  final Uint8List walkableGrid;
  final List<Point<int>> orderedPath;

  const LoadedBattleMap({
    required this.config,
    required this.width,
    required this.height,
    required this.tileWidth,
    required this.tileHeight,
    required this.groundFirstGid,
    required this.groundColumns,
    required this.groundTiles,
    required this.groundSheet,
    required this.objects,
    required this.objectImages,
    required this.walkableGrid,
    required this.orderedPath,
  });

  double get worldWidth => (width * tileWidth).toDouble();
  double get worldHeight => (height * tileHeight).toDouble();

  bool isWalkableTile(int tx, int ty) {
    if (tx < 0 || tx >= width || ty < 0 || ty >= height) return false;
    return walkableGrid[ty * width + tx] == 1;
  }

  bool isWalkablePixel(double worldX, double worldY) {
    final tx = (worldX / tileWidth).floor();
    final ty = (worldY / tileHeight).floor();
    return isWalkableTile(tx, ty);
  }

  ui.Offset tileCenter(Point<int> tile) {
    return ui.Offset(
      (tile.x + 0.5) * tileWidth,
      (tile.y + 0.5) * tileHeight,
    );
  }

  /// Returns the true pixel center of the walkable corridor containing [tile],
  /// centering monsters, hero spawn, and goal markers squarely in the road.
  ui.Offset corridorCenter(Point<int> tile) {
    if (!isWalkableTile(tile.x, tile.y)) return tileCenter(tile);

    int minX = tile.x;
    while (minX > 0 && isWalkableTile(minX - 1, tile.y)) {
      minX--;
    }
    int maxX = tile.x;
    while (maxX < width - 1 && isWalkableTile(maxX + 1, tile.y)) {
      maxX++;
    }

    int minY = tile.y;
    while (minY > 0 && isWalkableTile(tile.x, minY - 1)) {
      minY--;
    }
    int maxY = tile.y;
    while (maxY < height - 1 && isWalkableTile(tile.x, maxY + 1)) {
      maxY++;
    }

    final hSpan = maxX - minX + 1;
    final vSpan = maxY - minY + 1;

    final cx = (hSpan <= 4 && hSpan <= vSpan)
        ? ((minX + maxX + 1) / 2.0) * tileWidth
        : (tile.x + 0.5) * tileWidth;
    final cy = (vSpan <= 4 && vSpan < hSpan)
        ? ((minY + maxY + 1) / 2.0) * tileHeight
        : (tile.y + 0.5) * tileHeight;

    return ui.Offset(cx, cy);
  }
}
