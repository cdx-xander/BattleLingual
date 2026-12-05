import 'dart:ui' as ui;

import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Displays an animated standing sprite sliced cleanly from a hero sprite sheet.
class LobbyHeroSprite extends StatefulWidget {
  static final Map<String, ui.Image> _imageCache = {};
  static final Map<String, Future<ui.Image>> _pendingLoads = {};

  /// Preloads and caches a sprite sheet so switching heroes is instantaneous.
  static Future<ui.Image> preload(String assetPath) {
    final cached = _imageCache[assetPath];
    if (cached != null) {
      return Future<ui.Image>.value(cached);
    }

    return _pendingLoads.putIfAbsent(assetPath, () async {
      try {
        final data = await rootBundle.load(assetPath);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        _imageCache[assetPath] = frame.image;
        return frame.image;
      } finally {
        _pendingLoads.remove(assetPath);
      }
    });
  }

  final LobbyHero hero;
  final Duration frameDuration;

  const LobbyHeroSprite({
    super.key,
    required this.hero,
    this.frameDuration = const Duration(milliseconds: 115),
  });

  @override
  State<LobbyHeroSprite> createState() => _LobbyHeroSpriteState();
}

class _LobbyHeroSpriteState extends State<LobbyHeroSprite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ui.Image? _spriteSheet;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.frameDuration * widget.hero.frameCount,
    )..repeat();
    _spriteSheet = LobbyHeroSprite._imageCache[widget.hero.standingSpritePath];
    if (_spriteSheet == null) {
      _loadSprite(widget.hero.standingSpritePath);
    }
  }

  @override
  void didUpdateWidget(covariant LobbyHeroSprite oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hero.frameCount != widget.hero.frameCount ||
        oldWidget.frameDuration != widget.frameDuration) {
      _controller
        ..duration = widget.frameDuration * widget.hero.frameCount
        ..repeat();
    }
    if (oldWidget.hero.standingSpritePath != widget.hero.standingSpritePath) {
      final cached =
          LobbyHeroSprite._imageCache[widget.hero.standingSpritePath];
      _spriteSheet = cached;
      if (cached == null) {
        _loadSprite(widget.hero.standingSpritePath);
      }
    }
  }

  Future<void> _loadSprite(String assetPath) async {
    final image = await LobbyHeroSprite.preload(assetPath);
    if (mounted && widget.hero.standingSpritePath == assetPath) {
      setState(() => _spriteSheet = image);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _spriteSheet;
    if (image == null) {
      return const SizedBox.shrink();
    }

    final cellWidth = image.width / widget.hero.columns;
    final cellHeight = image.height / widget.hero.rows;
    final cellAspectRatio = cellWidth / cellHeight;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final frameIndex = (_controller.value * widget.hero.frameCount)
            .floor()
            .clamp(0, widget.hero.frameCount - 1);

        return AspectRatio(
          aspectRatio: cellAspectRatio,
          child: CustomPaint(
            painter: _SpriteSheetPainter(
              image: image,
              frameIndex: frameIndex,
              columns: widget.hero.columns,
              rows: widget.hero.rows,
            ),
          ),
        );
      },
    );
  }
}

class _SpriteSheetPainter extends CustomPainter {
  final ui.Image image;
  final int frameIndex;
  final int columns;
  final int rows;

  const _SpriteSheetPainter({
    required this.image,
    required this.frameIndex,
    required this.columns,
    required this.rows,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = image.width / columns;
    final cellHeight = image.height / rows;
    final col = frameIndex % columns;
    final row = frameIndex ~/ columns;

    final srcRect = Rect.fromLTWH(
      col * cellWidth,
      row * cellHeight,
      cellWidth,
      cellHeight,
    );

    final fitted = applyBoxFit(
      BoxFit.contain,
      Size(cellWidth, cellHeight),
      size,
    );
    final dstRect = Alignment.bottomCenter.inscribe(
      fitted.destination,
      Offset.zero & size,
    );

    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.drawImageRect(image, srcRect, dstRect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpriteSheetPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.frameIndex != frameIndex ||
        oldDelegate.columns != columns ||
        oldDelegate.rows != rows;
  }
}
