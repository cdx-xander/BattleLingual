import 'dart:math';

import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Builds a carved octagonal medieval plaque/shield path.
Path buildChamferedPath(Size size, double cornerLength) {
  final maxCut = max(3.0, size.shortestSide / 2);
  final cut = cornerLength.clamp(3.0, maxCut).toDouble();

  return Path()
    ..moveTo(cut, 0)
    ..lineTo(size.width - cut, 0)
    ..lineTo(size.width, cut)
    ..lineTo(size.width, size.height - cut)
    ..lineTo(size.width - cut, size.height)
    ..lineTo(cut, size.height)
    ..lineTo(0, size.height - cut)
    ..lineTo(0, cut)
    ..close();
}

/// Clips child widgets cleanly to the carved medieval plaque silhouette.
class ChamferedClipper extends CustomClipper<Path> {
  final double cornerLength;

  const ChamferedClipper({required this.cornerLength});

  @override
  Path getClip(Size size) => buildChamferedPath(size, cornerLength);

  @override
  bool shouldReclip(covariant ChamferedClipper oldClipper) {
    return cornerLength != oldClipper.cornerLength;
  }
}

/// Modernized medieval chamfered plaque with metallic bronze-gold bevel trim,
/// inner engraved groove, subtle torchlight top sheen, and corner rivets.
class AppPaintedPanel extends StatelessWidget {
  final Widget? child;

  final double? width;
  final double? height;

  final double borderWidth;
  final double cornerLength;

  final EdgeInsetsGeometry? padding;
  final List<Color>? backgroundColors;
  final List<Color>? borderColors;
  final Color? shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;
  final bool clipChild;

  const AppPaintedPanel({
    super.key,
    this.child,
    this.width,
    this.height,
    this.borderWidth = 2.4,
    this.cornerLength = 12.0,
    this.padding,
    this.backgroundColors,
    this.borderColors,
    this.shadowColor,
    this.shadowBlur = 10.0,
    this.shadowOffset = const Offset(0, 5),
    this.clipChild = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(
      padding: padding ?? ResponsiveUtils.paddingAll(context, 10),
      child: child,
    );

    if (clipChild) {
      content = ClipPath(
        clipper: ChamferedClipper(cornerLength: cornerLength),
        child: content,
      );
    }

    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: ChamferedFramePainter(
          borderWidth: borderWidth,
          cornerLength: cornerLength,
          backgroundColors: backgroundColors ?? AppColors.paintedBackgroundColor,
          borderColors: borderColors ?? AppColors.paintedBorderColor,
          shadowColor: shadowColor ?? AppColors.buttonShadow,
          shadowBlur: shadowBlur,
          shadowOffset: shadowOffset,
        ),
        child: content,
      ),
    );
  }
}

/// Shared custom painter for medieval carved plaques and beveled buttons.
class ChamferedFramePainter extends CustomPainter {
  final double borderWidth;
  final double cornerLength;
  final List<Color> backgroundColors;
  final List<Color> borderColors;
  final Color shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;

  const ChamferedFramePainter({
    required this.borderWidth,
    required this.cornerLength,
    this.backgroundColors = AppColors.paintedBackgroundColor,
    this.borderColors = AppColors.paintedBorderColor,
    this.shadowColor = AppColors.buttonShadow,
    this.shadowBlur = 10.0,
    this.shadowOffset = const Offset(0, 5),
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final maxCut = max(3.0, size.shortestSide / 2);
    final cut = cornerLength.clamp(3.0, maxCut).toDouble();
    final path = buildChamferedPath(size, cut);

    // Ambient drop shadow grounding the plaque
    if (shadowBlur > 0 || shadowOffset != Offset.zero) {
      final shadowPaint = Paint()
        ..color = shadowColor
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          shadowBlur.clamp(2.0, 14.0),
        );
      canvas.drawPath(path.shift(shadowOffset * 0.75), shadowPaint);
    }

    // Rich royal stone / bronze-gold fill
    final safeBg = backgroundColors.length >= 2
        ? backgroundColors
        : [
            backgroundColors.firstOrNull ?? AppColors.buttonBlueLight,
            backgroundColors.firstOrNull ?? AppColors.buttonBlueDark,
          ];
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: safeBg
              .map((c) => c.withValues(alpha: c.a == 1.0 ? 0.96 : c.a))
              .toList(),
        ).createShader(rect),
    );

    // Subtle warm top highlight & bottom depth inside the plaque
    if (size.width > 12 && size.height > 12) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, min(14.0, size.height * 0.25)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.11),
              Colors.transparent,
            ],
          ).createShader(rect),
      );
      canvas.restore();
    }

    // Crisp outer iron outline so gold trim stands out cleanly
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF07050E).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth + 1.2,
    );

    // Metallic bronze-gold beveled border
    final safeBorder = borderColors.length >= 2
        ? borderColors
        : [
            borderColors.firstOrNull ?? AppColors.buttonGoldMid,
            borderColors.firstOrNull ?? AppColors.buttonGoldDark,
          ];
    final frameStroke = borderWidth.clamp(1.2, 2.8);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: safeBorder,
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameStroke,
    );

    // Delicate inner engraved line & subtle brass studs on medium/large plaques
    if (size.shortestSide >= 44 && cut >= 6) {
      final inset = frameStroke + 1.8;
      final innerSize = Size(
        max(4.0, size.width - inset * 2),
        max(4.0, size.height - inset * 2),
      );
      final innerPath = buildChamferedPath(
        innerSize,
        max(2.0, cut - inset * 0.6),
      ).shift(Offset(inset, inset));
      canvas.drawPath(
        innerPath,
        Paint()
          ..color = AppColors.buttonGoldLight.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ChamferedFramePainter oldDelegate) {
    return borderWidth != oldDelegate.borderWidth ||
        cornerLength != oldDelegate.cornerLength ||
        shadowColor != oldDelegate.shadowColor ||
        shadowBlur != oldDelegate.shadowBlur ||
        shadowOffset != oldDelegate.shadowOffset ||
        !listEquals(backgroundColors, oldDelegate.backgroundColors) ||
        !listEquals(borderColors, oldDelegate.borderColors);
  }
}
