import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

class SignInPanel extends StatelessWidget {
  final bool termsAccepted;
  final ValueChanged<bool> onTermsChanged;
  final VoidCallback onViewTerms;
  final String? errorMessage;

  const SignInPanel({
    super.key,
    required this.termsAccepted,
    required this.onTermsChanged,
    required this.onViewTerms,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 16,
        vertical: 10,
      ),
      borderWidth: ResponsiveUtils.width(context, 3),
      cornerLength: ResponsiveUtils.width(context, 20),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
          AppText(
            text: 'Welcome, Adventurer!',
            color: AppColors.accentGold,
            fontWeight: FontWeight.bold,
            fontSize: ResponsiveUtils.fontSize(context, 22),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          Container(
            height: 2,
            margin: ResponsiveUtils.paddingSymmetric(context, horizontal: 28),
            color: AppColors.accentGold.withValues(alpha: 0.75),
          ),
          SizedBox(height: ResponsiveUtils.height(context, 8)),
          AppText(
            text:
                'Sign in with Google once to download Spanish lessons to your phone, play offline anytime, and automatically save your progress online.',
            color: AppColors.textPrimary,
            fontSize: ResponsiveUtils.fontSize(context, 13.5),
            textAlign: TextAlign.center,
            maxLines: 3,
          ),
          SizedBox(height: ResponsiveUtils.height(context, 8)),
          InkWell(
            onTap: () => onTermsChanged(!termsAccepted),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: ResponsiveUtils.paddingSymmetric(
                context,
                horizontal: 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: termsAccepted
                      ? AppColors.accentGold.withValues(alpha: 0.7)
                      : Colors.white24,
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: termsAccepted,
                      onChanged: (v) => onTermsChanged(v ?? false),
                      activeColor: AppColors.accentGold,
                      checkColor: AppColors.textOnParchment,
                      side: const BorderSide(
                        color: AppColors.accentGold,
                        width: 1.5,
                      ),
                    ),
                  ),
                  SizedBox(width: ResponsiveUtils.width(context, 6)),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppText(
                          text: 'I agree to the ',
                          fontSize: ResponsiveUtils.fontSize(context, 11),
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        GestureDetector(
                          onTap: onViewTerms,
                          child: AppText(
                            text: 'Terms & Privacy Policy',
                            fontSize: ResponsiveUtils.fontSize(context, 11),
                            fontWeight: FontWeight.bold,
                            color: AppColors.buttonGoldLight,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (errorMessage != null && errorMessage!.isNotEmpty) ...[
            SizedBox(height: ResponsiveUtils.height(context, 5)),
            AppText(
              text: errorMessage!,
              fontSize: ResponsiveUtils.fontSize(context, 10.5),
              color: const Color(0xFFFF8A8A),
              fontWeight: FontWeight.w600,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
            ],
          ),
        ),
      ),
    );
  }
}
