import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/cloud_sync_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/authentication/controller/sign_in_controller.dart';
import 'package:battlelingual/features/authentication/widgets/terms_privacy_dialog.dart';
import 'package:battlelingual/features/authentication/widgets/vocabulary_sync_dialog.dart';
import 'package:flutter/material.dart';

import '../widgets/google_sign_in_button.dart';
import '../widgets/sign_in_background.dart';
import '../widgets/sign_in_logo.dart';
import '../widgets/sign_in_panel.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  late final SignInController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SignInController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openTermsDialog() async {
    final accepted = await showTermsAndPrivacyDialog(context);
    if (!mounted) return;
    if (accepted == true) {
      _controller.setTermsAccepted(true);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final outcome = await _controller.attemptGoogleSignIn();
    if (!mounted || outcome == null) return;

    if (outcome.conflict != null) {
      final takeOver = await _showConflictDialog(outcome.conflict!);
      if (!mounted) return;
      if (takeOver == true) {
        final resolved = await _controller.resolveDeviceTakeOver();
        if (!mounted) return;
        if (resolved.success) {
          await showVocabularySyncDialog(context);
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, AppRoutes.lobby);
        }
      } else {
        _controller.cancelDeviceConflict();
      }
      return;
    }

    if (outcome.success) {
      await showVocabularySyncDialog(context);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.lobby);
    }
  }

  Future<bool?> _showConflictDialog(DeviceConflictInfo conflict) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: ResponsiveUtils.width(ctx, 430),
          ),
          child: AppPaintedPanel(
            padding: ResponsiveUtils.paddingAll(ctx, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.devices_rounded,
                      color: AppColors.accentAmber,
                    ),
                    SizedBox(width: ResponsiveUtils.width(ctx, 8)),
                    Expanded(
                      child: AppText(
                        text: 'Active Session on Another Device',
                        fontSize: ResponsiveUtils.fontSize(ctx, 15),
                        fontWeight: FontWeight.bold,
                        color: AppColors.accentGold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveUtils.height(ctx, 8)),
                AppText(
                  text:
                      'This account is currently active on ${conflict.otherDeviceName}. Only one device can play at the same time to protect your coins, gems, and achievements.',
                  fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                  color: Colors.white.withValues(alpha: 0.9),
                ),
                SizedBox(height: ResponsiveUtils.height(ctx, 12)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppPaintedButton(
                      height: ResponsiveUtils.height(ctx, 36),
                      width: ResponsiveUtils.width(ctx, 105),
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: AppText(
                        text: 'Cancel',
                        fontSize: ResponsiveUtils.fontSize(ctx, 12),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(ctx, 10)),
                    AppPaintedButton(
                      height: ResponsiveUtils.height(ctx, 36),
                      width: ResponsiveUtils.width(ctx, 185),
                      backgroundColors: AppColors.paintedGoldBackgroundColor,
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: AppText(
                        text: 'Play on This Device',
                        fontSize: ResponsiveUtils.fontSize(ctx, 12),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              const SignInBackground(),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: ResponsiveUtils.width(context, 520),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: ResponsiveUtils.height(context, 64),
                            child: const SignInLogo(),
                          ),
                          SizedBox(height: ResponsiveUtils.height(context, 10)),
                          SignInPanel(
                            termsAccepted: _controller.termsAccepted,
                            onTermsChanged: _controller.setTermsAccepted,
                            onViewTerms: _openTermsDialog,
                            errorMessage: _controller.errorMessage,
                          ),
                          SizedBox(height: ResponsiveUtils.height(context, 14)),
                          SizedBox(
                            width: ResponsiveUtils.width(context, 285),
                            height: ResponsiveUtils.height(context, 46),
                            child: GoogleSignInButton(
                              isLoading: _controller.isLoading,
                              onPressed: _handleGoogleSignIn,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
