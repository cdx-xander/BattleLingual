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
                        '1. Signing In & Account Privacy',
                        'BattleLingual uses your Google account to verify it is really you. Your hero name, coins, gems, unlocked heroes, battle history, and achievements are kept private to your own account.',
                      ),
                      _section(
                        context,
                        '2. Offline Play & Online Cloud Backup',
                        'Your lessons and progress are saved right on your phone so you can study and battle even without internet. When Auto-Sync is turned on and internet is connected, your progress is backed up safely to your online account so you can continue on another phone or after reinstalling.',
                      ),
                      _section(
                        context,
                        '3. One Device at a Time Protection',
                        'To keep your coins, gems, and progress from getting mixed up, only one phone can play on your account at the same time. If you open the game on a second phone, you can choose to switch play to that phone safely.',
                      ),
                      _section(
                        context,
                        '4. Profile Photos',
                        'Taking a photo with your camera or choosing one from your gallery is completely optional and is only used as your in-game player picture.',
                      ),
                      _section(
                        context,
                        '5. Safety & Problem Reports',
                        'You can view your backup history or send a safety report anytime from your Profile window in the Lobby.',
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
