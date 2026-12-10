import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Shown on a player's first visit to the Lobby to choose their hero name and
/// claim their 500 Coins + 100 Gems starter chest (with Aldric unlocked).
Future<void> showFirstEnterWelcomeModal(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => const _FirstEnterWelcomeModal(),
  );
}

class _FirstEnterWelcomeModal extends StatefulWidget {
  const _FirstEnterWelcomeModal();

  @override
  State<_FirstEnterWelcomeModal> createState() =>
      _FirstEnterWelcomeModalState();
}

class _FirstEnterWelcomeModalState extends State<_FirstEnterWelcomeModal> {
  late final TextEditingController _nameController;
  String? _errorText;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final current = GameStateService.instance.username;
    _nameController = TextEditingController(
      text: current == 'Adventurer' ? '' : current,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final err = await GameStateService.instance.claimOnboardingGift(
      _nameController.text,
    );
    if (!mounted) return;

    if (err != null) {
      setState(() {
        _submitting = false;
        _errorText = err;
      });
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final compact = viewInsetBottom > 40 || screenH < 320;

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(
          horizontal: ResponsiveUtils.width(context, 28),
          vertical: compact ? 8 : ResponsiveUtils.height(context, 16),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: ResponsiveUtils.width(context, 470),
            maxHeight: (screenH - viewInsetBottom - 16).clamp(160.0, 440.0),
          ),
          child: AppPaintedPanel(
            padding: ResponsiveUtils.paddingAll(context, compact ? 10 : 16),
            borderWidth: 3.5,
            cornerLength: 16,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.accentGold,
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 8)),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AppText(
                            text: 'Welcome to BattleLingual!',
                            fontSize: ResponsiveUtils.fontSize(context, 16),
                            fontWeight: FontWeight.bold,
                            color: AppColors.accentGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: ResponsiveUtils.height(context, compact ? 4 : 5)),
                  AppText(
                    text:
                        'Enter your player name to claim your starter gift. Hero Aldric is unlocked for you—earn Gems in battles to unlock Raven and Ryo!',
                    fontSize: ResponsiveUtils.fontSize(context, 10.5),
                    color: Colors.white.withValues(alpha: 0.9),
                    textAlign: TextAlign.center,
                  ),
                  if (!compact) ...[
                    SizedBox(height: ResponsiveUtils.height(context, 7)),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _rewardBadge(
                          context,
                          iconPath: AssetPaths.coinIcon,
                          label: '500 Coins',
                          color: AppColors.accentGold,
                        ),
                        _rewardBadge(
                          context,
                          iconPath: AssetPaths.gemIcon,
                          label: '100 Gems',
                          color: AppColors.highlightCyan,
                        ),
                        _heroStarterBadge(context),
                      ],
                    ),
                  ],
                  SizedBox(height: ResponsiveUtils.height(context, compact ? 6 : 8)),
                  TextField(
                    controller: _nameController,
                    maxLength: 20,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: ResponsiveUtils.fontSize(context, 13.5),
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      isDense: true,
                      hintText: 'Enter Player Name (e.g. Xander)',
                      hintStyle: TextStyle(
                        color: Colors.white54,
                        fontSize: ResponsiveUtils.fontSize(context, 12),
                      ),
                      prefixIcon: const Icon(
                        Icons.person_rounded,
                        color: AppColors.accentGold,
                      ),
                      filled: true,
                      fillColor: Colors.black.withValues(alpha: 0.35),
                      errorText: _errorText,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppColors.accentGold.withValues(alpha: 0.6),
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.accentGold,
                          width: 2,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.error,
                          width: 1.8,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.error,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: ResponsiveUtils.height(context, compact ? 8 : 12)),
                  AppPaintedButton(
                    height: ResponsiveUtils.height(context, 40),
                    width: ResponsiveUtils.width(context, 240),
                    backgroundColors: AppColors.paintedGoldBackgroundColor,
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.textOnParchment,
                            ),
                          )
                        : AppText(
                            text: 'Claim 500 Coins & 100 Gems',
                            fontSize: ResponsiveUtils.fontSize(context, 12.2),
                            fontWeight: FontWeight.bold,
                            color: AppColors.textOnParchment,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rewardBadge(
    BuildContext context, {
    required String iconPath,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 1.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            iconPath,
            width: ResponsiveUtils.scale(context, 18),
            height: ResponsiveUtils.scale(context, 18),
          ),
          SizedBox(width: ResponsiveUtils.width(context, 6)),
          AppText(
            text: label,
            fontSize: ResponsiveUtils.fontSize(context, 11.5),
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ],
      ),
    );
  }

  Widget _heroStarterBadge(BuildContext context) {
    return Container(
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.8),
          width: 1.4,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.shield_rounded,
            size: ResponsiveUtils.scale(context, 16),
            color: AppColors.buttonGoldLight,
          ),
          SizedBox(width: ResponsiveUtils.width(context, 5)),
          AppText(
            text: 'Hero: Aldric',
            fontSize: ResponsiveUtils.fontSize(context, 11.5),
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
