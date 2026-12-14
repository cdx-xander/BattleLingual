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

/// A sliced tilesheet layer referenced by TMX ground tile GIDs.
class GroundTileset {
  final int firstGid;
  final int columns;
  final int tileCount;
  final ui.Image sheet;

  const GroundTileset({
    required this.firstGid,
    required this.columns,
    required this.tileCount,
    required this.sheet,
  });

  bool containsGid(int gid) => gid >= firstGid && gid < firstGid + tileCount;
}

/// Fully parsed and decoded TMX map ready for viewport-culled canvas rendering.
class LoadedBattleMap {
  final BattleMapConfig config;
  final int width;
  final int height;
  final int tileWidth;
  final int tileHeight;
  final List<GroundTileset> groundTilesets;
  final Int32List groundTiles;
  final Map<int, ui.Image> groundTileSprites;
  final List<TiledMapObject> objects;
  final Map<String, ui.Image> objectImages;
  final Uint8List walkableGrid;
  final List<Point<int>> orderedPath;
  final ui.Image? miniMapImage;

  const LoadedBattleMap({
    required this.config,
    required this.width,
    required this.height,
    required this.tileWidth,
    required this.tileHeight,
    required this.groundTilesets,
    required this.groundTiles,
    required this.groundTileSprites,
    required this.objects,
    required this.objectImages,
    required this.walkableGrid,
    required this.orderedPath,
    this.miniMapImage,
  });

  /// Convenience accessor for the primary ground tileset.
  GroundTileset get primaryGroundTileset => groundTilesets.first;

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

  /// Returns true when a square footprint of half-size [margin] centered at
  /// ([cx], [cy]) sits strictly inside walkable road tiles (never poking off-path).
  bool isFootprintWalkable(double cx, double cy, {double margin = 17.0}) {
    return isWalkablePixel(cx, cy) &&
        isWalkablePixel(cx - margin, cy) &&
        isWalkablePixel(cx + margin, cy) &&
        isWalkablePixel(cx, cy - margin) &&
        isWalkablePixel(cx, cy + margin) &&
        isWalkablePixel(cx - margin, cy - margin) &&
        isWalkablePixel(cx + margin, cy - margin) &&
        isWalkablePixel(cx - margin, cy + margin) &&
        isWalkablePixel(cx + margin, cy + margin);
  }

  /// Nudges ([x], [y]) minimally inward if near a corridor wall or corner so its
  /// full [margin] footprint stays completely inside walkable path tiles.
  ui.Offset clampCenterToPath(double x, double y, {double margin = 17.0}) {
    if (isFootprintWalkable(x, y, margin: margin)) {
      return ui.Offset(x, y);
    }

    const step = 4.0;
    final maxOffset = max(tileWidth, tileHeight).toDouble();
    for (double radius = step; radius <= maxOffset; radius += step) {
      const dirs = [
        ui.Offset(1, 0),
        ui.Offset(-1, 0),
        ui.Offset(0, 1),
        ui.Offset(0, -1),
        ui.Offset(1, 1),
        ui.Offset(-1, 1),
        ui.Offset(1, -1),
        ui.Offset(-1, -1),
      ];
      for (final d in dirs) {
        final nx = x + d.dx * radius;
        final ny = y + d.dy * radius;
        if (isFootprintWalkable(nx, ny, margin: margin)) {
          return ui.Offset(nx, ny);
        }
      }
    }
    return ui.Offset(x, y);
  }

  ui.Offset tileCenter(Point<int> tile) {
    return ui.Offset(
      (tile.x + 0.5) * tileWidth,
      (tile.y + 0.5) * tileHeight,
    );
  }

  /// Returns the true pixel center of the walkable corridor containing [tile],
  /// centering monsters, hero spawn, flags, and goal markers inside the road
  /// even at corners and dead-end tips.
  ui.Offset corridorCenter(Point<int> tile, {double margin = 17.0}) {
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

    double cx = (hSpan <= 4 && hSpan <= vSpan)
        ? ((minX + maxX + 1) / 2.0) * tileWidth
        : (tile.x + 0.5) * tileWidth;
    double cy = (vSpan <= 4 && vSpan < hSpan)
        ? ((minY + maxY + 1) / 2.0) * tileHeight
        : (tile.y + 0.5) * tileHeight;

    // At L-turns and wide corners, pull away from adjacent outer wall toward the
    // 2-tile centerline so sprites never overhang non-walkable borders.
    if (hSpan > 4) {
      final leftOpen = isWalkableTile(tile.x - 1, tile.y);
      final rightOpen = isWalkableTile(tile.x + 1, tile.y);
      if (!leftOpen && rightOpen) {
        cx = (tile.x + 1.0) * tileWidth;
      } else if (leftOpen && !rightOpen) {
        cx = tile.x.toDouble() * tileWidth;
      }
    }
    if (vSpan > 4) {
      final upOpen = isWalkableTile(tile.x, tile.y - 1);
      final downOpen = isWalkableTile(tile.x, tile.y + 1);
      if (!upOpen && downOpen) {
        cy = (tile.y + 1.0) * tileHeight;
      } else if (upOpen && !downOpen) {
        cy = tile.y.toDouble() * tileHeight;
      }
    }

    return clampCenterToPath(cx, cy, margin: margin);
  }
}
