import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

class SplashLoadingSection extends StatelessWidget {
  final double progress;
  final String status;

  const SplashLoadingSection({
    super.key,
    required this.progress,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          text: status,
          color: AppColors.surfaceParchment,
          fontSize: ResponsiveUtils.fontSize(context, 14),
          fontWeight: FontWeight.w600,
          shadows: const [
            Shadow(
              color: AppColors.buttonShadow,
              blurRadius: 4,
              offset: Offset(0, 1.5),
            ),
          ],
        ),
        SizedBox(height: ResponsiveUtils.height(context, 8)),
        Container(
          height: ResponsiveUtils.height(context, 13),
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.backgroundDark.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.buttonGoldMid,
              width: ResponsiveUtils.width(context, 1.8),
            ),
            boxShadow: const [
              BoxShadow(
                color: AppColors.buttonShadow,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: progress.clamp(0.0, 1.0),
              ),
              duration: const Duration(milliseconds: 500),
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  value: value,
                  backgroundColor: Colors.transparent,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.accentGold,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
