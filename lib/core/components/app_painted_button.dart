import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Beveled medieval shield-button with tactile press animation and sound effect.
class AppPaintedButton extends StatefulWidget {
  final Widget? child;
  final VoidCallback? onPressed;

  final double? width;
  final double? height;

  final double borderWidth;
  final double cornerLength;

  final EdgeInsetsGeometry? padding;
  final List<Color>? backgroundColors;
  final List<Color>? borderColors;
  final Color? shadowColor;
  final String? sfxPath;

  const AppPaintedButton({
    super.key,
    this.child,
    this.onPressed,
    this.width,
    this.height,
    this.borderWidth = 2.2,
    this.cornerLength = 10.0,
    this.padding,
    this.backgroundColors,
    this.borderColors,
    this.shadowColor,
    this.sfxPath,
  });

  @override
  State<AppPaintedButton> createState() => _AppPaintedButtonState();
}

class _AppPaintedButtonState extends State<AppPaintedButton> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed == null) return;
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_isPressed) return;
    setState(() => _isPressed = false);
    AudioService.instance.playSfx(widget.sfxPath ?? AssetPaths.sfxSelect);
    widget.onPressed?.call();
  }

  void _handleTapCancel() {
    if (!_isPressed) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      behavior: HitTestBehavior.opaque,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 110),
        opacity: isEnabled ? 1.0 : 0.65,
        child: AnimatedScale(
          scale: _isPressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 95),
          curve: Curves.easeOut,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: CustomPaint(
              painter: ChamferedFramePainter(
                borderWidth: widget.borderWidth,
                cornerLength: widget.cornerLength,
                backgroundColors:
                    widget.backgroundColors ?? AppColors.paintedBackgroundColor,
                borderColors:
                    widget.borderColors ?? AppColors.paintedBorderColor,
                shadowColor: widget.shadowColor ?? AppColors.buttonShadow,
                shadowBlur: _isPressed ? 3.0 : 8.0,
                shadowOffset:
                    _isPressed ? const Offset(0, 2) : const Offset(0, 4),
              ),
              child: Padding(
                padding:
                    widget.padding ?? ResponsiveUtils.paddingAll(context, 8),
                child: Center(
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
