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

    final List<_GroundSheetSpec> sheetSpecs = [];
    final Map<int, String> gidToImagePath = {};

    for (final match in _tilesetTagRegex.allMatches(tmxXml)) {
      final attrs = _parseAttrs(match.group(1) ?? '');
      final firstGid = int.parse(attrs['firstgid'] ?? '1');
      final body = match.group(2) ?? '';
      final tsxSource = attrs['source'];

      if (tsxSource != null && tsxSource.isNotEmpty) {
        final tsxPath = _resolveAssetPath(baseDir, tsxSource);
        final tsxDir = tsxPath.substring(0, tsxPath.lastIndexOf('/') + 1);
        final tsxXml = await rootBundle.loadString(tsxPath);
        _collectInlineTileImages(
          xmlBody: tsxXml,
          firstGid: firstGid,
          baseDir: tsxDir,
          out: gidToImagePath,
        );
      } else {
        // Inline tileset: either individual <tile><image/></tile> sprites or a sheet <image/>.
        final hasInlineImages = _collectInlineTileImages(
          xmlBody: body,
          firstGid: firstGid,
          baseDir: baseDir,
          out: gidToImagePath,
        );
        final sheetImgMatch = _imageTagRegex.firstMatch(body);
        if (!hasInlineImages && sheetImgMatch != null) {
          final imgAttrs = _parseAttrs(sheetImgMatch.group(1) ?? '');
          final columns = int.parse(attrs['columns'] ?? '32');
          final tileCount = int.parse(attrs['tilecount'] ?? '8192');
          sheetSpecs.add(
            _GroundSheetSpec(
              firstGid: firstGid,
              columns: columns,
              tileCount: tileCount,
              imagePath: _resolveAssetPath(baseDir, imgAttrs['source'] ?? ''),
            ),
          );
        } else if (hasInlineImages && sheetImgMatch != null) {
          // Some maps attach <tile><properties/></tile> and a sheet <image/> together,
          // check if first <image> precedes any <tile> tag (meaning it's the sheet itself).
          final firstTilePos = body.indexOf('<tile');
          if (firstTilePos == -1 || sheetImgMatch.start < firstTilePos) {
            final imgAttrs = _parseAttrs(sheetImgMatch.group(1) ?? '');
            final columns = int.parse(attrs['columns'] ?? '8');
            final tileCount = int.parse(attrs['tilecount'] ?? '8');
            sheetSpecs.add(
              _GroundSheetSpec(
                firstGid: firstGid,
                columns: columns,
                tileCount: tileCount,
                imagePath: _resolveAssetPath(baseDir, imgAttrs['source'] ?? ''),
              ),
            );
          }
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

    // Collect any per-tile sprite overlays referenced directly inside the Ground layer.
    final Map<int, String> groundSpritePaths = {};
    final Set<String> neededOverlayImages = {};
    for (final gid in groundTiles) {
      if (gid <= 0) continue;
      if (sheetSpecs.any((s) => gid >= s.firstGid && gid < s.firstGid + s.tileCount)) {
        continue;
      }
      final spritePath = gidToImagePath[gid];
      if (spritePath != null) {
        groundSpritePaths[gid] = spritePath;
        neededOverlayImages.add(spritePath);
      }
    }

    // Parse objects and skip any whose footprint collides with the walkable road.
    final List<TiledMapObject> objects = [];

    for (final objMatch in _objectTagRegex.allMatches(tmxXml)) {
      final attrs = _parseAttrs(objMatch.group(1) ?? '');
      final gid = int.tryParse(attrs['gid'] ?? '');
      if (gid == null) continue;
      final imgPath = gidToImagePath[gid];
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
      neededOverlayImages.add(imgPath);
    }

    objects.sort((a, b) => a.bottom.compareTo(b.bottom));

    // Decode all ground tilesheets + needed sprite images in parallel.
    final sheetFutures = Future.wait(
      sheetSpecs.map((s) => _decodeAssetImage(s.imagePath)),
    );
    final overlayPaths = neededOverlayImages.toList();
    final overlayFutures = Future.wait(overlayPaths.map(_decodeAssetImage));

    final decodedSheets = await sheetFutures;
    final decodedOverlays = await overlayFutures;

    final groundTilesets = [
      for (int i = 0; i < sheetSpecs.length; i++)
        GroundTileset(
          firstGid: sheetSpecs[i].firstGid,
          columns: sheetSpecs[i].columns,
          tileCount: sheetSpecs[i].tileCount,
          sheet: decodedSheets[i],
        ),
    ]..sort((a, b) => b.firstGid.compareTo(a.firstGid));

    final objectImages = <String, ui.Image>{
      for (int i = 0; i < overlayPaths.length; i++)
        overlayPaths[i]: decodedOverlays[i],
    };
    final groundTileSprites = <int, ui.Image>{
      for (final entry in groundSpritePaths.entries)
        if (objectImages[entry.value] != null) entry.key: objectImages[entry.value]!,
    };

    final miniMapImage = _renderMiniMapThumbnail(
      width: width,
      height: height,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      groundTilesets: groundTilesets,
      groundTiles: groundTiles,
      groundTileSprites: groundTileSprites,
      objects: objects,
      objectImages: objectImages,
    );

    return LoadedBattleMap(
      config: config,
      width: width,
      height: height,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      groundTilesets: groundTilesets,
      groundTiles: groundTiles,
      groundTileSprites: groundTileSprites,
      objects: objects,
      objectImages: objectImages,
      walkableGrid: walkableGrid,
      orderedPath: orderedPath,
      miniMapImage: miniMapImage,
    );
  }

  static ui.Image? _renderMiniMapThumbnail({
    required int width,
    required int height,
    required int tileWidth,
    required int tileHeight,
    required List<GroundTileset> groundTilesets,
    required Int32List groundTiles,
    required Map<int, ui.Image> groundTileSprites,
    required List<TiledMapObject> objects,
    required Map<String, ui.Image> objectImages,
  }) {
    final worldW = width * tileWidth.toDouble();
    final worldH = height * tileHeight.toDouble();
    if (worldW <= 0 || worldH <= 0) return null;

    const maxThumbDim = 260.0;
    final scale = maxThumbDim / max(worldW, worldH);
    final outW = max(32, (worldW * scale).round());
    final outH = max(24, (worldH * scale).round());

    try {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(
        recorder,
        ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      );
      canvas.scale(scale, scale);

      final tilePaint = ui.Paint()..filterQuality = ui.FilterQuality.low;
      final objPaint = ui.Paint()..filterQuality = ui.FilterQuality.low;
      final tw = tileWidth.toDouble();
      final th = tileHeight.toDouble();
      final baseSheet = groundTilesets.isNotEmpty ? groundTilesets.last : null;

      for (int ty = 0; ty < height; ty++) {
        final rowOffset = ty * width;
        for (int tx = 0; tx < width; tx++) {
          final gid = groundTiles[rowOffset + tx];
          if (gid <= 0) continue;

          final sprite = groundTileSprites[gid];
          if (sprite != null) {
            if (baseSheet != null) {
              canvas.drawImageRect(
                baseSheet.sheet,
                ui.Rect.fromLTWH(0, 0, tw, th),
                ui.Rect.fromLTWH(tx * tw, ty * th, tw, th),
                tilePaint,
              );
            }
            canvas.drawImageRect(
              sprite,
              ui.Rect.fromLTWH(
                0,
                0,
                sprite.width.toDouble(),
                sprite.height.toDouble(),
              ),
              ui.Rect.fromLTWH(tx * tw, ty * th, tw, th),
              tilePaint,
            );
            continue;
          }

          for (final ts in groundTilesets) {
            if (ts.containsGid(gid)) {
              final idx = gid - ts.firstGid;
              final sx = (idx % ts.columns) * tw;
              final sy = (idx ~/ ts.columns) * th;
              canvas.drawImageRect(
                ts.sheet,
                ui.Rect.fromLTWH(sx, sy, tw, th),
                ui.Rect.fromLTWH(tx * tw, ty * th, tw, th),
                tilePaint,
              );
              break;
            }
          }
        }
      }

      for (final obj in objects) {
        final img = objectImages[obj.imagePath];
        if (img == null) continue;
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          ui.Rect.fromLTWH(obj.x, obj.y, obj.width, obj.height),
          objPaint,
        );
      }

      final picture = recorder.endRecording();
      final image = picture.toImageSync(outW, outH);
      picture.dispose();
      return image;
    } catch (_) {
      return null;
    }
  }

  static bool _collectInlineTileImages({
    required String xmlBody,
    required int firstGid,
    required String baseDir,
    required Map<int, String> out,
  }) {
    bool foundImage = false;
    for (final tileMatch in _tileTagRegex.allMatches(xmlBody)) {
      final id = int.parse(tileMatch.group(1)!);
      final tileBody = tileMatch.group(2) ?? '';
      final imgMatch = _imageTagRegex.firstMatch(tileBody);
      if (imgMatch == null) continue;
      final imgAttrs = _parseAttrs(imgMatch.group(1) ?? '');
      final src = imgAttrs['source'];
      if (src != null && src.isNotEmpty) {
        out[firstGid + id] = _resolveAssetPath(baseDir, src);
        foundImage = true;
      }
    }
    return foundImage;
  }

  static String _resolveAssetPath(String baseDir, String relativePath) {
    final normalized = relativePath.replaceAll('\\', '/');
    return Uri(path: baseDir).resolve(normalized).path;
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

class _GroundSheetSpec {
  final int firstGid;
  final int columns;
  final int tileCount;
  final String imagePath;

  const _GroundSheetSpec({
    required this.firstGid,
    required this.columns,
    required this.tileCount,
    required this.imagePath,
  });
}
