import 'dart:async';

import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

enum AppNoticeTone {
  success,
  warning,
  error,
}

OverlayEntry? _activeNoticeEntry;
Timer? _activeNoticeTimer;

/// Removes any active centered notice immediately (safe on dispose/reset).
void dismissCenterNoticeModal() {
  _activeNoticeTimer?.cancel();
  _activeNoticeTimer = null;
  if (_activeNoticeEntry?.mounted ?? false) {
    _activeNoticeEntry?.remove();
  }
  _activeNoticeEntry = null;
}

/// Shows a medieval parchment/steel notification modal in the exact center of the
/// screen that vanishes automatically after [duration] (default: 2 seconds).
void showCenterNoticeModal(
  BuildContext context, {
  required String message,
  AppNoticeTone tone = AppNoticeTone.warning,
  Duration duration = const Duration(seconds: 2),
  bool playDefaultSfx = true,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  dismissCenterNoticeModal();

  if (playDefaultSfx &&
      (tone == AppNoticeTone.error || tone == AppNoticeTone.warning)) {
    unawaited(AudioService.instance.playError());
  }

  final entry = OverlayEntry(
    builder: (overlayContext) => _CenteredNoticeLayer(
      message: message,
      tone: tone,
    ),
  );

  _activeNoticeEntry = entry;
  overlay.insert(entry);
  _activeNoticeTimer = Timer(duration, dismissCenterNoticeModal);
}

class _CenteredNoticeLayer extends StatefulWidget {
  final String message;
  final AppNoticeTone tone;

  const _CenteredNoticeLayer({
    required this.message,
    required this.tone,
  });

  @override
  State<_CenteredNoticeLayer> createState() => _CenteredNoticeLayerState();
}

class _CenteredNoticeLayerState extends State<_CenteredNoticeLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..forward();
    _scale = CurvedAnimation(parent: _anim, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (
      Color accent,
      IconData icon,
      String heading,
      List<Color> borderColors,
    ) = switch (widget.tone) {
      AppNoticeTone.success => (
          AppColors.success,
          Icons.check_circle_rounded,
          'SUCCESS',
          const [
            AppColors.success,
            AppColors.buttonGoldLight,
            AppColors.success,
          ],
        ),
      AppNoticeTone.warning => (
          AppColors.accentAmber,
          Icons.warning_amber_rounded,
          'NOTICE',
          const [
            AppColors.accentGold,
            AppColors.buttonGoldLight,
            AppColors.accentAmber,
          ],
        ),
      AppNoticeTone.error => (
          AppColors.error,
          Icons.error_outline_rounded,
          'UNABLE TO PROCEED',
          const [
            AppColors.error,
            AppColors.accentAmber,
            AppColors.error,
          ],
        ),
    };

    return Positioned.fill(
      child: IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: FadeTransition(
              opacity: _anim,
              child: ScaleTransition(
                scale: _scale,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: ResponsiveUtils.width(context, 360),
                    minWidth: ResponsiveUtils.width(context, 230),
                  ),
                  child: Padding(
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 20,
                    ),
                    child: AppPaintedPanel(
                      cornerLength: ResponsiveUtils.scale(context, 13),
                      borderWidth: 2.3,
                      borderColors: borderColors,
                      shadowBlur: 18,
                      shadowOffset: const Offset(0, 6),
                      padding: ResponsiveUtils.paddingSymmetric(
                        context,
                        horizontal: 18,
                        vertical: 13,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                color: accent,
                                size: ResponsiveUtils.scale(context, 20),
                              ),
                              SizedBox(
                                width: ResponsiveUtils.width(context, 7),
                              ),
                              AppText(
                                text: heading,
                                fontSize:
                                    ResponsiveUtils.fontSize(context, 11.5),
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                                color: accent,
                              ),
                            ],
                          ),
                          SizedBox(height: ResponsiveUtils.height(context, 6)),
                          AppText(
                            text: widget.message,
                            textAlign: TextAlign.center,
                            fontSize: ResponsiveUtils.fontSize(context, 12.5),
                            fontWeight: FontWeight.w600,
                            color: AppColors.surfaceParchment,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
