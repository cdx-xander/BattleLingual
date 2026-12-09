import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Displays BattleLingual's Terms of Service and Privacy Policy notice.
Future<bool?> showTermsAndPrivacyDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => const _TermsPrivacyDialog(),
  );
}

class _TermsPrivacyDialog extends StatelessWidget {
  const _TermsPrivacyDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 40,
        vertical: 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ResponsiveUtils.width(context, 560),
          maxHeight: ResponsiveUtils.height(context, 310),
        ),
        child: AppPaintedPanel(
          padding: ResponsiveUtils.paddingAll(context, 16),
          borderWidth: 3.5,
          cornerLength: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.privacy_tip_rounded,
                    color: AppColors.accentGold,
                  ),
                  SizedBox(width: ResponsiveUtils.width(context, 8)),
                  Expanded(
                    child: AppText(
                      text: 'Terms of Service & Privacy Policy',
                      fontSize: ResponsiveUtils.fontSize(context, 16),
                      fontWeight: FontWeight.bold,
                      color: AppColors.accentGold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
              Divider(
                color: AppColors.accentGold.withValues(alpha: 0.4),
                height: 12,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _section(
                        context,
                        '1. Account Authentication & Data Scope',
                        'BattleLingual uses Google Sign-In through Firebase Authentication to verify your identity. Game progress (player name, coins, gems, unlocked heroes, battle reports, achievements, and activity logs) is stored strictly under your unique user account.',
                      ),
                      _section(
                        context,
                        '2. Offline SQLite Storage & Cloud Backup',
                        'Your adventure works offline using an encrypted-scoped local SQLite database on your device. When Auto-Sync is enabled and internet is available, progress is safely backed up and merged with Firebase Firestore so you can continue across devices.',
                      ),
                      _section(
                        context,
                        '3. Single Active Session Protection',
                        'To prevent progress corruption or coin/gem duplication, only one device may hold an active play session per account at a time. Signing in on a second device lets you take over or cancel safely.',
                      ),
                      _section(
                        context,
                        '4. Profile Photos & Permissions',
                        'Updating your profile picture with the camera or gallery is optional and used solely for your in-game adventurer avatar.',
                      ),
                      _section(
                        context,
                        '5. Fair Play & Security Reporting',
                        'You may inspect backup/restore logs or report suspicious account activity anytime from your Profile & Security Hub.',
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: ResponsiveUtils.height(context, 10)),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppPaintedButton(
                    height: ResponsiveUtils.height(context, 38),
                    width: ResponsiveUtils.width(context, 105),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: AppText(
                      text: 'Close',
                      fontSize: ResponsiveUtils.fontSize(context, 13),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(width: ResponsiveUtils.width(context, 10)),
                  AppPaintedButton(
                    height: ResponsiveUtils.height(context, 38),
                    width: ResponsiveUtils.width(context, 160),
                    backgroundColors: AppColors.paintedGoldBackgroundColor,
                    onPressed: () => Navigator.of(context).pop(true),
                    child: AppText(
                      text: 'Accept Terms',
                      fontSize: ResponsiveUtils.fontSize(context, 13),
                      fontWeight: FontWeight.bold,
                      color: AppColors.textOnParchment,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, String body) {
    return Padding(
      padding: EdgeInsets.only(bottom: ResponsiveUtils.height(context, 8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: title,
            fontSize: ResponsiveUtils.fontSize(context, 12),
            fontWeight: FontWeight.bold,
            color: AppColors.buttonGoldLight,
          ),
          SizedBox(height: ResponsiveUtils.height(context, 2)),
          AppText(
            text: body,
            fontSize: ResponsiveUtils.fontSize(context, 10.5),
            color: Colors.white.withValues(alpha: 0.9),
            height: 1.32,
          ),
        ],
      ),
    );
  }
}
