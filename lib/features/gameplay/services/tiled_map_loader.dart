import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:battlelingual/features/gameplay/data/map_paths_data.dart';
import 'package:battlelingual/features/gameplay/models/tiled_map_data.dart';
import 'package:flutter/services.dart';

/// Parses Tiled `.tmx` + `.tsx` map assets, slices tilesheets, and prepares walkable paths.
class TiledMapLoader {
  TiledMapLoader._();

  static final RegExp _mapTagRegex = RegExp(r'<map\s+([^>]+)>');
  static final RegExp _attrRegex = RegExp(r'(\w+)="([^"]*)"');
  static final RegExp _tilesetTagRegex =
      RegExp(r'<tileset\s+([^>]+)(?:/>|>([\s\S]*?)</tileset>)');
  static final RegExp _imageTagRegex = RegExp(r'<image\s+([^>]+)/?>');
  static final RegExp _csvDataRegex =
      RegExp(r'<data\s+encoding="csv">([\s\S]*?)</data>');
  static final RegExp _tileTagRegex =
      RegExp(r'<tile\s+id="(\d+)"[^>]*>([\s\S]*?)</tile>');
  static final RegExp _objectTagRegex = RegExp(r'<object\s+([^>]+)/?>');

  static Future<LoadedBattleMap> load(BattleMapConfig config) async {
    final tmxXml = await rootBundle.loadString(config.tmxPath);
    final baseDir = config.tmxPath.substring(
      0,
      config.tmxPath.lastIndexOf('/') + 1,
    );

    final mapAttrs = _parseAttrs(_mapTagRegex.firstMatch(tmxXml)?.group(1) ?? '');
    final width = int.parse(mapAttrs['width'] ?? '${config.width}');
    final height = int.parse(mapAttrs['height'] ?? '${config.height}');
    final tileWidth = int.parse(mapAttrs['tilewidth'] ?? '32');
    final tileHeight = int.parse(mapAttrs['tileheight'] ?? '32');

    int groundFirstGid = 1;
    int groundColumns = 32;
    String groundImagePath = '';
    final Map<int, String> objectGidToPath = {};

    for (final match in _tilesetTagRegex.allMatches(tmxXml)) {
      final attrs = _parseAttrs(match.group(1) ?? '');
      final firstGid = int.parse(attrs['firstgid'] ?? '1');
      final body = match.group(2) ?? '';
      final tsxSource = attrs['source'];

      if (tsxSource != null && tsxSource.isNotEmpty) {
        final tsxXml = await rootBundle.loadString('$baseDir$tsxSource');
        for (final tileMatch in _tileTagRegex.allMatches(tsxXml)) {
          final id = int.parse(tileMatch.group(1)!);
          final tileBody = tileMatch.group(2) ?? '';
          final imgMatch = _imageTagRegex.firstMatch(tileBody);
          if (imgMatch != null) {
            final imgAttrs = _parseAttrs(imgMatch.group(1) ?? '');
            final src = imgAttrs['source'];
            if (src != null && src.isNotEmpty) {
              objectGidToPath[firstGid + id] = '$baseDir$src';
            }
          }
        }
      } else {
        groundFirstGid = firstGid;
        groundColumns = int.parse(attrs['columns'] ?? '32');
        final imgMatch = _imageTagRegex.firstMatch(body);
        if (imgMatch != null) {
          final imgAttrs = _parseAttrs(imgMatch.group(1) ?? '');
          groundImagePath = '$baseDir${imgAttrs['source'] ?? ''}';
        }
      }
    }

    // Parse ground CSV layer.
    final csvRaw = _csvDataRegex.firstMatch(tmxXml)?.group(1) ?? '';
    final tokens = csvRaw
        .replaceAll(RegExp(r'\s+'), '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .toList();
    final groundTiles = Int32List(width * height);
    final limit = min(tokens.length, groundTiles.length);
    for (int i = 0; i < limit; i++) {
      groundTiles[i] = int.tryParse(tokens[i]) ?? 0;
    }

    // Build walkable grid from verified spans.
    final walkableGrid = _buildWalkableGrid(width, height, config.pathSpans);
    final orderedPath = _computeCenterlinePath(
      width: width,
      height: height,
      walkableGrid: walkableGrid,
      start: config.startTile,
      end: config.endTile,
    );

    // Parse objects and skip any whose footprint collides with the walkable road.
    final List<TiledMapObject> objects = [];
    final Set<String> neededObjectImages = {};

    for (final objMatch in _objectTagRegex.allMatches(tmxXml)) {
      final attrs = _parseAttrs(objMatch.group(1) ?? '');
      final gid = int.tryParse(attrs['gid'] ?? '');
      if (gid == null) continue;
      final imgPath = objectGidToPath[gid];
      if (imgPath == null) continue;

      final x = double.tryParse(attrs['x'] ?? '0') ?? 0;
      final bottomY = double.tryParse(attrs['y'] ?? '0') ?? 0;
      final objW = double.tryParse(attrs['width'] ?? '0') ?? 0;
      final objH = double.tryParse(attrs['height'] ?? '0') ?? 0;
      if (objW <= 0 || objH <= 0) continue;

      final topY = bottomY - objH;
      if (_overlapsPath(
        x: x,
        y: topY,
        w: objW,
        h: objH,
        tileW: tileWidth,
        tileH: tileHeight,
        mapW: width,
        mapH: height,
        walkableGrid: walkableGrid,
      )) {
        continue;
      }

      objects.add(
        TiledMapObject(
          x: x,
          y: topY,
          width: objW,
          height: objH,
          imagePath: imgPath,
        ),
      );
      neededObjectImages.add(imgPath);
    }

    objects.sort((a, b) => a.bottom.compareTo(b.bottom));

    // Decode ground sheet + needed object sprites in parallel.
    final groundFuture = _decodeAssetImage(groundImagePath);
    final objImagePaths = neededObjectImages.toList();
    final objDecoded = await Future.wait(objImagePaths.map(_decodeAssetImage));
    final objectImages = <String, ui.Image>{
      for (int i = 0; i < objImagePaths.length; i++)
        objImagePaths[i]: objDecoded[i],
    };
    final groundSheet = await groundFuture;

    return LoadedBattleMap(
      config: config,
      width: width,
      height: height,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      groundFirstGid: groundFirstGid,
      groundColumns: groundColumns,
      groundTiles: groundTiles,
      groundSheet: groundSheet,
      objects: objects,
      objectImages: objectImages,
      walkableGrid: walkableGrid,
      orderedPath: orderedPath,
    );
  }

  static Future<ui.Image> _decodeAssetImage(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Map<String, String> _parseAttrs(String raw) {
    final map = <String, String>{};
    for (final m in _attrRegex.allMatches(raw)) {
      map[m.group(1)!] = m.group(2)!;
    }
    return map;
  }

  static Uint8List _buildWalkableGrid(int width, int height, String spansRaw) {
    final grid = Uint8List(width * height);
    for (final entry in spansRaw.split(';')) {
      if (entry.isEmpty) continue;
      final parts = entry.split(':');
      if (parts.length != 2) continue;
      final y = int.parse(parts[0]);
      final range = parts[1].split('-');
      final xStart = int.parse(range[0]);
      final xEnd = int.parse(range[1]);
      for (int x = xStart; x <= xEnd; x++) {
        if (x >= 0 && x < width && y >= 0 && y < height) {
          grid[y * width + x] = 1;
        }
      }
    }
    return grid;
  }

  static bool _overlapsPath({
    required double x,
    required double y,
    required double w,
    required double h,
    required int tileW,
    required int tileH,
    required int mapW,
    required int mapH,
    required Uint8List walkableGrid,
  }) {
    final minTx = max(0, (x / tileW).floor());
    final maxTx = min(mapW - 1, ((x + w) / tileW).floor());
    final minTy = max(0, (y / tileH).floor());
    final maxTy = min(mapH - 1, ((y + h) / tileH).floor());
    for (int ty = minTy; ty <= maxTy; ty++) {
      for (int tx = minTx; tx <= maxTx; tx++) {
        if (walkableGrid[ty * mapW + tx] == 1) {
          return true;
        }
      }
    }
    return false;
  }

  static List<Point<int>> _computeCenterlinePath({
    required int width,
    required int height,
    required Uint8List walkableGrid,
    required Point<int> start,
    required Point<int> end,
  }) {
    final total = width * height;
    final startIdx = start.y * width + start.x;
    final endIdx = end.y * width + end.x;

    // 1. Compute distance-from-wall clearance so paths prefer the road center.
    final clearance = Int32List(total)..fillRange(0, total, -1);
    final clearQueue = Queue<int>();
    for (int i = 0; i < total; i++) {
      if (walkableGrid[i] == 0) {
        clearance[i] = 0;
        clearQueue.add(i);
      }
    }
    const dx = [1, -1, 0, 0];
    const dy = [0, 0, 1, -1];
    while (clearQueue.isNotEmpty) {
      final cur = clearQueue.removeFirst();
      final cx = cur % width;
      final cy = cur ~/ width;
      final nextClear = clearance[cur] + 1;
      for (int d = 0; d < 4; d++) {
        final nx = cx + dx[d];
        final ny = cy + dy[d];
        if (nx < 0 || nx >= width || ny < 0 || ny >= height) continue;
        final next = ny * width + nx;
        if (clearance[next] == -1) {
          clearance[next] = nextClear;
          clearQueue.add(next);
        }
      }
    }

    // 2. Weighted Dijkstra preferring higher wall clearance (centerline) and fewer turns.
    final dist = Int32List(total)..fillRange(0, total, 1 << 29);
    final parent = Int32List(total)..fillRange(0, total, -1);
    final dirTo = Int8List(total)..fillRange(0, total, -1);
    final settled = Uint8List(total);
    final open = <int>[startIdx];
    dist[startIdx] = 0;

    while (open.isNotEmpty) {
      int bestPos = 0;
      for (int i = 1; i < open.length; i++) {
        if (dist[open[i]] < dist[open[bestPos]]) {
          bestPos = i;
        }
      }
      final cur = open.removeAt(bestPos);
      if (settled[cur] == 1) continue;
      settled[cur] = 1;
      if (cur == endIdx) break;

      final cx = cur % width;
      final cy = cur ~/ width;
      for (int d = 0; d < 4; d++) {
        final nx = cx + dx[d];
        final ny = cy + dy[d];
        if (nx < 0 || nx >= width || ny < 0 || ny >= height) continue;
        final next = ny * width + nx;
        if (walkableGrid[next] == 0 || settled[next] == 1) continue;

        final clearBonus = min(clearance[next], 4) * 3;
        final turnPenalty = (dirTo[cur] != -1 && dirTo[cur] != d) ? 2 : 0;
        final stepCost = max(2, 16 - clearBonus + turnPenalty);
        final cand = dist[cur] + stepCost;
        if (cand < dist[next]) {
          dist[next] = cand;
          parent[next] = cur;
          dirTo[next] = d;
          open.add(next);
        }
      }
    }

    final path = <Point<int>>[];
    int trace = endIdx;
    if (parent[trace] == -1 && trace != startIdx) {
      return [start, end];
    }
    while (trace != -1) {
      path.add(Point<int>(trace % width, trace ~/ width));
      if (trace == startIdx) break;
      trace = parent[trace];
    }
    return path.reversed.toList();
  }
}
