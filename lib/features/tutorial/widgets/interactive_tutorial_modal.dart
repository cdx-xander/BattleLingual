import 'dart:async';
import 'dart:math';

import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/tutorial/controller/tutorial_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Describes a live UI target and coaching message for one step of [GuidedTourLayer].
class TourTargetSpec {
  final TutorialTourStep step;
  final GlobalKey targetKey;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String message;
  final String? tapPrompt;
  final String? nextButtonLabel;
  final VoidCallback? onNextPressed;
  final bool blockOutsideTaps;
  final double holePadding;

  const TourTargetSpec({
    required this.step,
    required this.targetKey,
    required this.icon,
    this.accentColor = AppColors.accentGold,
    required this.title,
    required this.message,
    this.tapPrompt,
    this.nextButtonLabel,
    this.onNextPressed,
    this.blockOutsideTaps = true,
    this.holePadding = 8.0,
  });
}

/// Overlay host that spotlights a real UI target on the current screen, passes pointer
/// taps through inside the glowing spotlight, blocks accidental taps outside, and shows
/// a compact non-overlapping coaching plaque with Skip / Next actions.
class GuidedTourLayer extends StatefulWidget {
  final List<TourTargetSpec> targets;

  const GuidedTourLayer({
    super.key,
    required this.targets,
  });

  @override
  State<GuidedTourLayer> createState() => _GuidedTourLayerState();
}

class _GuidedTourLayerState extends State<GuidedTourLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  Rect? _targetRect;
  TutorialTourStep? _lastMeasuredStep;
  Size? _lastViewportSize;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    TutorialController.instance.addListener(_onTourUpdated);
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant GuidedTourLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleMeasure();
  }

  @override
  void dispose() {
    TutorialController.instance.removeListener(_onTourUpdated);
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _onTourUpdated() {
    if (!mounted) return;
    setState(() {
      _targetRect = null;
      _lastMeasuredStep = null;
    });
    _scheduleMeasure();
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measureActiveTarget();
    });
  }

  TourTargetSpec? _activeSpec() {
    final step = TutorialController.instance.currentStep;
    if (step == null) return null;
    for (final t in widget.targets) {
      if (t.step == step) return t;
    }
    return null;
  }

  void _measureActiveTarget() {
    final spec = _activeSpec();
    if (spec == null) {
      if (_targetRect != null) {
        setState(() {
          _targetRect = null;
          _lastMeasuredStep = null;
        });
      }
      return;
    }

    final layerBox = context.findRenderObject() as RenderBox?;
    final targetContext = spec.targetKey.currentContext;
    final targetBox = targetContext?.findRenderObject() as RenderBox?;

    if (layerBox == null ||
        !layerBox.hasSize ||
        targetBox == null ||
        !targetBox.attached ||
        !targetBox.hasSize) {
      // Retry on the next frame while async lists/maps finish laying out.
      Future<void>.delayed(const Duration(milliseconds: 60), () {
        if (mounted) _scheduleMeasure();
      });
      return;
    }

    final topLeft = targetBox.localToGlobal(Offset.zero, ancestor: layerBox);
    final raw = topLeft & targetBox.size;
    final pad = spec.holePadding;
    final screen = layerBox.size;
    final nextRect = Rect.fromLTRB(
      max(4.0, raw.left - pad),
      max(4.0, raw.top - pad),
      min(screen.width - 4.0, raw.right + pad),
      min(screen.height - 4.0, raw.bottom + pad),
    );

    if (_targetRect != nextRect ||
        _lastMeasuredStep != spec.step ||
        _lastViewportSize != screen) {
      setState(() {
        _targetRect = nextRect;
        _lastMeasuredStep = spec.step;
        _lastViewportSize = screen;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TutorialController.instance,
      builder: (context, _) {
        final tour = TutorialController.instance;
        final spec = _activeSpec();
        if (!tour.isActive || spec == null) {
          return const SizedBox.shrink();
        }

        if (_lastMeasuredStep != spec.step) {
          _scheduleMeasure();
        }

        final screenSize = MediaQuery.sizeOf(context);
        final hole = _targetRect;

        final cardW = min(
          ResponsiveUtils.width(context, 310),
          screenSize.width - 28,
        ).clamp(220.0, 360.0);
        final cardMaxH = min(
          ResponsiveUtils.height(context, 178),
          screenSize.height - 28,
        ).clamp(130.0, 210.0);

        final cardOffset = _pickTooltipPosition(
          screen: screenSize,
          hole: hole,
          cardWidth: cardW,
          cardHeight: cardMaxH,
        );

        return Positioned.fill(
          child: Stack(
            children: [
              // Dimmed spotlight layer that passes pointer hits ONLY inside `hole`.
              Positioned.fill(
                child: _SpotlightHitBlocker(
                  passThroughRect: hole,
                  blockOutside: spec.blockOutsideTaps,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _SpotlightScrimPainter(
                            holeRect: hole,
                            pulse: _pulseCtrl.value,
                            accentColor: spec.accentColor,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),

              // Pulsing "TAP HERE" pill adjacent to interactive spotlight targets.
              if (hole != null && spec.tapPrompt != null)
                _buildTapCallout(
                  context,
                  screenSize: screenSize,
                  hole: hole,
                  prompt: spec.tapPrompt!,
                ),

              // Compact medieval coach card placed cleanly away from the highlighted control.
              Positioned(
                left: cardOffset.dx,
                top: cardOffset.dy,
                width: cardW,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: cardMaxH),
                  child: AppPaintedPanel(
                    key: const ValueKey('tour_coach_panel'),
                    cornerLength: ResponsiveUtils.scale(context, 13),
                    borderWidth: 2.8,
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 13,
                      vertical: 10,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color:
                                      spec.accentColor.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: spec.accentColor,
                                    width: 1.3,
                                  ),
                                ),
                                child: Icon(
                                  spec.icon,
                                  color: spec.accentColor,
                                  size: ResponsiveUtils.scale(context, 15),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      text:
                                          'GUIDE • STEP ${tour.stepNumber}/${tour.totalSteps}',
                                      fontSize:
                                          ResponsiveUtils.fontSize(context, 8.5),
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.9,
                                      color: AppColors.highlightCyan,
                                    ),
                                    AppText(
                                      text: spec.title,
                                      fontSize: ResponsiveUtils.fontSize(
                                          context, 12.5),
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.accentGold,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                key: const ValueKey('tour_skip_button'),
                                onTap: () => unawaited(tour.skipOrFinishTour()),
                                borderRadius: BorderRadius.circular(6),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  child: AppText(
                                    text: 'Skip',
                                    fontSize:
                                        ResponsiveUtils.fontSize(context, 10.5),
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: ResponsiveUtils.height(context, 6)),
                          AppText(
                            text: spec.message,
                            fontSize: ResponsiveUtils.fontSize(context, 10.8),
                            color: AppColors.textPrimary,
                            height: 1.3,
                          ),
                          if (spec.nextButtonLabel != null &&
                              spec.onNextPressed != null) ...[
                            SizedBox(height: ResponsiveUtils.height(context, 8)),
                            Align(
                              alignment: Alignment.centerRight,
                              child: AppPaintedButton(
                                key: const ValueKey('tour_next_button'),
                                height: ResponsiveUtils.height(context, 31),
                                cornerLength: ResponsiveUtils.scale(context, 8),
                                borderWidth: 2.0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 2,
                                ),
                                backgroundColors:
                                    AppColors.paintedGoldBackgroundColor,
                                onPressed: spec.onNextPressed,
                                child: AppText(
                                  text: spec.nextButtonLabel!,
                                  fontSize:
                                      ResponsiveUtils.fontSize(context, 11),
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textOnParchment,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTapCallout(
    BuildContext context, {
    required Size screenSize,
    required Rect hole,
    required String prompt,
  }) {
    final showAbove = hole.top > 44;
    final badgeY = showAbove
        ? (hole.top - 28).clamp(8.0, screenSize.height - 32.0)
        : (hole.bottom + 6).clamp(8.0, screenSize.height - 32.0);
    final badgeX = (hole.center.dx - 70).clamp(8.0, screenSize.width - 154.0);

    return Positioned(
      left: badgeX,
      top: badgeY,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (context, child) {
            final dy = sin(_pulseCtrl.value * pi) * (showAbove ? -3.0 : 3.0);
            return Transform.translate(offset: Offset(0, dy), child: child);
          },
          child: AppPaintedPanel(
            cornerLength: 7,
            borderWidth: 1.6,
            backgroundColors: AppColors.paintedGoldBackgroundColor,
            shadowBlur: 8,
            shadowOffset: const Offset(0, 2),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  showAbove
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: 13,
                  color: AppColors.textOnParchment,
                ),
                const SizedBox(width: 4),
                AppText(
                  text: prompt,
                  fontSize: ResponsiveUtils.fontSize(context, 9.5),
                  fontWeight: FontWeight.w900,
                  color: AppColors.textOnParchment,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Offset _pickTooltipPosition({
    required Size screen,
    required Rect? hole,
    required double cardWidth,
    required double cardHeight,
  }) {
    final center = Offset(
      (screen.width - cardWidth) / 2,
      (screen.height - cardHeight) / 2,
    );
    if (hole == null) return center;

    // Candidate non-overlapping anchors prioritized opposite the spotlight hole.
    final bool holeOnLeft = hole.center.dx < screen.width * 0.5;
    final bool holeOnTop = hole.center.dy < screen.height * 0.5;

    final double rightX = (screen.width - cardWidth - 18).clamp(14.0, screen.width);
    final double leftX = 18.0;
    final double bottomY =
        (screen.height - cardHeight - 16).clamp(14.0, screen.height - 40);
    final double topY = 18.0;

    final candidates = <Offset>[
      Offset(holeOnLeft ? rightX : leftX, holeOnTop ? bottomY : topY),
      Offset(holeOnLeft ? rightX : leftX, center.dy),
      Offset(center.dx, holeOnTop ? bottomY : topY),
      Offset(hole.right + 16, center.dy),
      Offset(hole.left - cardWidth - 16, center.dy),
    ];

    for (final c in candidates) {
      final double x = c.dx
          .clamp(12.0, max(12.0, screen.width - cardWidth - 12.0))
          .toDouble();
      final double y = c.dy
          .clamp(12.0, max(12.0, screen.height - cardHeight - 12.0))
          .toDouble();
      final rect = Rect.fromLTWH(x, y, cardWidth, cardHeight);
      if (!rect.overlaps(hole.inflate(6))) {
        return Offset(x, y);
      }
    }

    return Offset(
      center.dx
          .clamp(12.0, max(12.0, screen.width - cardWidth - 12.0))
          .toDouble(),
      center.dy
          .clamp(12.0, max(12.0, screen.height - cardHeight - 12.0))
          .toDouble(),
    );
  }
}

/// Blocks pointer hits outside [passThroughRect] so guided steps force or protect taps
/// on the spotlighted widget without letting stray background taps fire.
class _SpotlightHitBlocker extends SingleChildRenderObjectWidget {
  final Rect? passThroughRect;
  final bool blockOutside;

  const _SpotlightHitBlocker({
    required this.passThroughRect,
    required this.blockOutside,
    required super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderSpotlightHitBlocker(
      passThroughRect: passThroughRect,
      blockOutside: blockOutside,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSpotlightHitBlocker renderObject,
  ) {
    renderObject
      ..passThroughRect = passThroughRect
      ..blockOutside = blockOutside;
  }
}

class _RenderSpotlightHitBlocker extends RenderProxyBox {
  Rect? passThroughRect;
  bool blockOutside;

  _RenderSpotlightHitBlocker({
    required this.passThroughRect,
    required this.blockOutside,
  });

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    final hole = passThroughRect;
    if (!blockOutside || (hole != null && hole.contains(position))) {
      // Allow pointer events inside the cutout (or when non-blocking) to reach underlying UI.
      return false;
    }
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}

class _SpotlightScrimPainter extends CustomPainter {
  final Rect? holeRect;
  final double pulse;
  final Color accentColor;

  const _SpotlightScrimPainter({
    required this.holeRect,
    required this.pulse,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final hole = holeRect;

    if (hole == null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xB807050E),
      );
      return;
    }

    final rrect = RRect.fromRectAndRadius(hole, const Radius.circular(12));
    final holePath = Path()..addRRect(rrect);
    final combined = Path.combine(PathOperation.difference, fullPath, holePath);

    canvas.drawPath(
      combined,
      Paint()..color = const Color(0xBD07050E),
    );

    // Outer pulsing gold halo + crisp medieval border around the spotlight target
    final haloRRect = rrect.inflate(2.0 + pulse * 3.5);
    canvas.drawRRect(
      haloRRect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.42 - pulse * 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.buttonGoldLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(covariant _SpotlightScrimPainter oldDelegate) {
    return holeRect != oldDelegate.holeRect ||
        pulse != oldDelegate.pulse ||
        accentColor != oldDelegate.accentColor;
  }
}
