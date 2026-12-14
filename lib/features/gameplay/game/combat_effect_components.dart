import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Animated Flame projectile travelling between Hero and Monster, spawning an impact burst on hit.
class CombatProjectileComponent extends Component {
  final bool isHeroAttack;
  final Offset start;
  final Offset end;
  final double delay;
  final double duration;
  final Color primaryColor;
  final Color secondaryColor;
  final bool isBoss;

  double _elapsed = 0;

  CombatProjectileComponent({
    required this.isHeroAttack,
    required this.start,
    required this.end,
    required this.delay,
    required this.duration,
    required this.primaryColor,
    required this.secondaryColor,
    this.isBoss = false,
  }) : super(priority: 30);

  @override
  void update(double dt) {
    _elapsed += dt;
    if (_elapsed >= delay + duration) {
      parent?.add(
        CombatImpactComponent(
          isHeroAttack: isHeroAttack,
          center: end,
          primaryColor: primaryColor,
          secondaryColor: secondaryColor,
          isBoss: isBoss,
        ),
      );
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    if (_elapsed < delay) return;
    final rawProgress = ((_elapsed - delay) / duration).clamp(0.0, 1.0);
    final t = Curves.easeOutCubic.transform(rawProgress);

    if (isHeroAttack) {
      _drawHeroPower(canvas, t);
    } else {
      _drawMonsterPaper(canvas, t);
    }
  }

  void _drawHeroPower(Canvas canvas, double t) {
    final pos = Offset.lerp(start, end, t)!;
    final delta = end - start;
    final dist = delta.distance;
    final dir = dist > 0.001 ? delta / dist : const Offset(1, 0);
    final perp = Offset(-dir.dy, dir.dx);
    final tailStart = Offset.lerp(start, pos, 0.35)!;

    canvas.drawLine(
      tailStart,
      pos,
      Paint()
        ..color = secondaryColor.withValues(alpha: 0.35)
        ..strokeWidth = 11.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset.lerp(tailStart, pos, 0.25)!,
      pos,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.78)
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset.lerp(tailStart, pos, 0.55)!,
      pos,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    for (int i = 1; i <= 6; i++) {
      final sampleT = (t - i * 0.09).clamp(0.0, 1.0);
      final samplePos = Offset.lerp(start, end, sampleT)! +
          perp * (sin((t * 14) + i * 1.4) * (2.5 + i * 0.45));
      final alpha = ((1.0 - i / 7.0) * 0.85).clamp(0.0, 1.0);
      canvas.drawCircle(
        samplePos,
        max(1.2, 3.6 - i * 0.4),
        Paint()..color = primaryColor.withValues(alpha: alpha),
      );
    }

    canvas.drawCircle(
      pos,
      14.0,
      Paint()..color = secondaryColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      pos,
      9.5,
      Paint()..color = primaryColor.withValues(alpha: 0.58),
    );

    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(t * pi * 3.5);
    final flarePath = Path();
    for (int i = 0; i < 8; i++) {
      final angle = i * (pi / 4);
      final r = i.isEven ? 12.0 : 3.2;
      final px = cos(angle) * r;
      final py = sin(angle) * r;
      if (i == 0) {
        flarePath.moveTo(px, py);
      } else {
        flarePath.lineTo(px, py);
      }
    }
    flarePath.close();
    canvas.drawPath(
      flarePath,
      Paint()..color = primaryColor.withValues(alpha: 0.95),
    );
    canvas.restore();

    canvas.drawCircle(pos, 4.5, Paint()..color = Colors.white);
  }

  void _drawMonsterPaper(Canvas canvas, double t) {
    final basePos = Offset.lerp(start, end, t)!;
    final arcY = -sin(t * pi) * 14.0;
    final pos = Offset(basePos.dx, basePos.dy + arcY);
    final auraColor =
        isBoss ? const Color(0xFFAB47BC) : const Color(0xFFE53935);

    for (int i = 1; i <= 4; i++) {
      final sampleT = (t - i * 0.06).clamp(0.0, 1.0);
      final sBase = Offset.lerp(start, end, sampleT)!;
      final sArc = -sin(sampleT * pi) * 14.0;
      canvas.drawCircle(
        Offset(sBase.dx, sBase.dy + sArc),
        max(1.5, 5.0 - i * 0.8),
        Paint()..color = auraColor.withValues(alpha: 0.32 - i * 0.06),
      );
    }

    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(t * pi * 4.8);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-9, -7, 18, 14),
        const Radius.circular(3),
      ),
      Paint()..color = auraColor.withValues(alpha: 0.38),
    );

    const paperRect = Rect.fromLTWH(-7.5, -5.5, 15, 11);
    canvas.drawRect(
      paperRect.shift(const Offset(1, 1.2)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawRect(paperRect, Paint()..color = const Color(0xFFF6E7C8));
    canvas.drawRect(
      paperRect,
      Paint()
        ..color = const Color(0xFF6D4C41)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    final inkPaint = Paint()
      ..color = const Color(0xFF4E342E).withValues(alpha: 0.78)
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(-4.5, -2.5), const Offset(4.5, -2.5), inkPaint);
    canvas.drawLine(const Offset(-4.5, 0.0), const Offset(3.5, 0.0), inkPaint);
    canvas.drawLine(const Offset(-4.5, 2.5), const Offset(4.0, 2.5), inkPaint);

    canvas.restore();
  }
}

/// Expanding hit burst rendered by Flame when a projectile reaches its target.
class CombatImpactComponent extends Component {
  static const double _duration = 0.34;

  final bool isHeroAttack;
  final Offset center;
  final Color primaryColor;
  final Color secondaryColor;
  final bool isBoss;

  double _elapsed = 0;

  CombatImpactComponent({
    required this.isHeroAttack,
    required this.center,
    required this.primaryColor,
    required this.secondaryColor,
    this.isBoss = false,
  }) : super(priority: 31);

  @override
  void update(double dt) {
    _elapsed += dt;
    if (_elapsed >= _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final p = (_elapsed / _duration).clamp(0.0, 1.0);
    final fade = (1.0 - p).clamp(0.0, 1.0);

    if (isHeroAttack) {
      canvas.drawCircle(
        center,
        6.0 + p * 30.0,
        Paint()
          ..color = primaryColor.withValues(alpha: fade * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 * fade + 0.5,
      );
      canvas.drawCircle(
        center,
        4.0 + p * 18.0,
        Paint()
          ..color = secondaryColor.withValues(alpha: fade * 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * fade + 0.4,
      );
      if (p < 0.45) {
        final flashAlpha = (1.0 - p / 0.45) * 0.85;
        canvas.drawCircle(
          center,
          13.0 * (1.0 - p),
          Paint()..color = Colors.white.withValues(alpha: flashAlpha),
        );
      }
      for (int i = 0; i < 10; i++) {
        final angle = (i / 10.0) * 2 * pi + 0.3;
        final r = 5.0 + p * 28.0;
        final sparkPos = Offset(
          center.dx + cos(angle) * r,
          center.dy + sin(angle) * r,
        );
        canvas.drawCircle(
          sparkPos,
          max(1.0, 2.8 * fade),
          Paint()..color = primaryColor.withValues(alpha: fade),
        );
      }
    } else {
      final hitColor =
          isBoss ? const Color(0xFFAB47BC) : const Color(0xFFFF5252);
      canvas.drawCircle(
        center,
        5.0 + p * 20.0,
        Paint()
          ..color = hitColor.withValues(alpha: fade * 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * fade + 0.4,
      );
      for (int i = 0; i < 6; i++) {
        final angle = (i / 6.0) * 2 * pi + p * 1.4;
        final r = 4.0 + p * 20.0;
        final scrapPos = Offset(
          center.dx + cos(angle) * r,
          center.dy + sin(angle) * r,
        );
        canvas.save();
        canvas.translate(scrapPos.dx, scrapPos.dy);
        canvas.rotate(angle + p * 4.0);
        canvas.drawRect(
          const Rect.fromLTWH(-2.5, -1.8, 5, 3.6),
          Paint()
            ..color = const Color(0xFFF6E7C8).withValues(alpha: fade * 0.95),
        );
        canvas.restore();
      }
    }
  }
}

/// Floating combat damage label inside Flame world.
class FloatingDamageComponent extends Component {
  static const double _duration = 0.85;

  final String text;
  final Color color;
  final double fontSize;
  final double delay;
  final double worldX;
  final double worldY;

  double _elapsed = 0;

  FloatingDamageComponent({
    required this.text,
    required this.color,
    required this.worldX,
    required this.worldY,
    this.fontSize = 12.5,
    this.delay = 0.24,
  }) : super(priority: 35);

  @override
  void update(double dt) {
    _elapsed += dt;
    if (_elapsed >= delay + _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    if (_elapsed < delay) return;
    final p = ((_elapsed - delay) / _duration).clamp(0.0, 1.0);
    final opacity = (1.0 - p).clamp(0.0, 1.0);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color.withValues(alpha: opacity),
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: opacity),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(worldX - tp.width / 2, worldY - p * 24));
  }
}
