import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/cloud_sync_service.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/authentication/widgets/terms_privacy_dialog.dart';
import 'package:battlelingual/features/authentication/widgets/vocabulary_sync_dialog.dart';
import 'package:flutter/material.dart';

import '../widgets/sign_in_background.dart';
import '../widgets/sign_in_logo.dart';
import '../widgets/sign_in_panel.dart';
import '../widgets/google_sign_in_button.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool _termsAccepted = false;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _openTermsDialog() async {
    final accepted = await showTermsAndPrivacyDialog(context);
    if (!mounted) return;
    if (accepted == true) {
      setState(() {
        _termsAccepted = true;
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isLoading) return;
    if (!_termsAccepted) {
      setState(() {
        _errorMessage =
            'Please accept the Terms & Privacy Policy before signing in.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final outcome = await GameStateService.instance.signInWithGoogle(
      termsAccepted: _termsAccepted,
    );

    if (!mounted) return;

    if (outcome.conflict != null) {
      setState(() => _isLoading = false);
      final takeOver = await _showConflictDialog(outcome.conflict!);
      if (!mounted) return;
      if (takeOver == true) {
        setState(() => _isLoading = true);
        final resolved =
            await GameStateService.instance.resolvePendingSignInTakeOver();
        if (!mounted) return;
        setState(() => _isLoading = false);
        if (resolved.success) {
          await showVocabularySyncDialog(context);
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, AppRoutes.lobby);
        } else {
          setState(() => _errorMessage = resolved.errorMessage);
        }
      } else {
        GameStateService.instance.clearPendingSignInConflict();
      }
      return;
    }

    setState(() => _isLoading = false);

    if (outcome.success) {
      await showVocabularySyncDialog(context);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.lobby);
    } else {
      setState(() {
        _errorMessage = outcome.errorMessage ?? 'Unable to sign in.';
      });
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
                      height: ResponsiveUtils.height(ctx, 38),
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
                      height: ResponsiveUtils.height(ctx, 38),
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
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SignInBackground(),
          Positioned(
            top: ResponsiveUtils.height(context, 16),
            left: 0,
            right: 0,
            height: ResponsiveUtils.height(context, 65),
            child: const SignInLogo(),
          ),
          Positioned(
            top: ResponsiveUtils.height(context, 88),
            left: ResponsiveUtils.width(context, 160),
            right: ResponsiveUtils.width(context, 160),
            height: ResponsiveUtils.height(context, 200),
            child: SignInPanel(
              termsAccepted: _termsAccepted,
              onTermsChanged: (val) {
                setState(() {
                  _termsAccepted = val;
                  if (val) _errorMessage = null;
                });
              },
              onViewTerms: _openTermsDialog,
              errorMessage: _errorMessage,
            ),
          ),
          Positioned(
            left: ResponsiveUtils.width(context, 235),
            right: ResponsiveUtils.width(context, 235),
            height: ResponsiveUtils.height(context, 48),
            bottom: ResponsiveUtils.height(context, 26),
            child: GoogleSignInButton(
              isLoading: _isLoading,
              onPressed: _handleGoogleSignIn,
            ),
          ),
        ],
      ),
    );
  }
}
