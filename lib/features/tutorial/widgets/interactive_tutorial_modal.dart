import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Shows a beginner-friendly, simple-English walkthrough of how to use
/// BattleLingual and how to learn Spanish step by step.
Future<void> showInteractiveTutorialModal(
  BuildContext context, {
  bool markCompletedOnClose = true,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !markCompletedOnClose,
    builder: (_) => _InteractiveTutorialModal(
      markCompletedOnClose: markCompletedOnClose,
    ),
  );
}

class _TutorialStepData {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final List<String> points;
  final String tip;

  const _TutorialStepData({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.points,
    required this.tip,
  });
}

const List<_TutorialStepData> _steps = [
  _TutorialStepData(
    icon: Icons.school_rounded,
    accent: AppColors.accentGold,
    title: 'Welcome! How to Learn Spanish Here',
    subtitle: 'Three simple steps anyone can follow — even if you are brand new!',
    points: [
      '1. Study First: Open the Library to see new Spanish words and listen to how they sound.',
      '2. Play & Practice: Enter a battle stage and match the Spanish word above each monster to the right English meaning.',
      '3. Review Missed Words: Any word you miss comes back in later battles so you remember it for good!',
    ],
    tip: 'Tip: Just 5 to 10 minutes a day helps you remember dozens of new words.',
  ),
  _TutorialStepData(
    icon: Icons.home_rounded,
    accent: AppColors.highlightCyan,
    title: 'Getting Around the Lobby',
    subtitle: 'What every button on your main screen does:',
    points: [
      'Library (Bottom Left): Your Spanish study book with pronunciation guides and sample sentences.',
      'Upgrade (Bottom Center): Spend Coins earned from battles to make your hero stronger.',
      'Play (Bottom Right): Pick a topic (like Greetings or Numbers) and start a monster battle!',
      'Shop & Achievements (Right Side): Unlock heroes Raven & Ryo with Gems, and claim bonus rewards.',
      'Top-Left Profile: Tap your picture anytime to change your name/photo, back up progress, or view battle reports.',
    ],
    tip: 'Tip: Only Aldric starts unlocked — win battles and claim achievements to earn Gems for Raven and Ryo!',
  ),
  _TutorialStepData(
    icon: Icons.record_voice_over_rounded,
    accent: Color(0xFF9DF2A8),
    title: 'Step 1: Study Words in the Library',
    subtitle: 'Do not worry if you know zero Spanish yet!',
    points: [
      'Tap Library in the Lobby and choose an easy topic like Greetings (Hola = Hello).',
      'Read the easy sound guide (like OH-lah) and sample sentence for each word.',
      'Tap Listen (Normal or Slow) to hear how the Spanish word is spoken clearly.',
    ],
    tip: 'Tip: Turn on Slow speed when hearing a new word for the first time.',
  ),
  _TutorialStepData(
    icon: Icons.sports_esports_rounded,
    accent: AppColors.accentAmber,
    title: 'Step 2: How to Battle Monsters',
    subtitle: 'Walking and answering questions on the adventure map:',
    points: [
      'Slide the round joystick on the bottom-left (or use arrow keys) to walk along the road.',
      'Walk close to a monster to start a word challenge — pick the right English translation from 4 choices.',
      'Need to hear it again? Tap the small Speaker icon right next to the Spanish word above the monster!',
      'Correct answers unleash a hero attack! Wrong answers keep the same question so you can try again.',
    ],
    tip: 'Tip: Defeat every monster on the road and step onto the glowing FINISH circle to win!',
  ),
  _TutorialStepData(
    icon: Icons.cloud_done_rounded,
    accent: AppColors.buttonGoldLight,
    title: 'Play Offline & Save Online Safely',
    subtitle: 'Keep learning anywhere — at school, on a bus, or at home!',
    points: [
      'Offline Ready: Once lessons finish downloading after sign-in, you can study and battle even without Wi-Fi.',
      'Automatic Cloud Save: Whenever internet returns, new teacher-added words update automatically and your progress backs up to your Google account.',
      'Real-Time Achievements: Every word solved and monster defeated moves your achievement bars forward automatically.',
    ],
    tip: 'You are ready! Tap "Open Study Library" below or "Start Playing!" to begin.',
  ),
];

class _InteractiveTutorialModal extends StatefulWidget {
  final bool markCompletedOnClose;

  const _InteractiveTutorialModal({required this.markCompletedOnClose});

  @override
  State<_InteractiveTutorialModal> createState() =>
      _InteractiveTutorialModalState();
}

class _InteractiveTutorialModalState extends State<_InteractiveTutorialModal> {
  int _pageIndex = 0;

  Future<void> _finish({bool openLibrary = false}) async {
    if (widget.markCompletedOnClose) {
      await GameStateService.instance.markTutorialCompleted();
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    if (openLibrary) {
      Navigator.of(context).pushNamed(AppRoutes.library);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_pageIndex];
    final isLast = _pageIndex == _steps.length - 1;
    final screenH = MediaQuery.sizeOf(context).height;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 28,
        vertical: 14,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ResponsiveUtils.width(context, 580),
          maxHeight: (screenH - 28).clamp(240.0, 440.0),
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
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: step.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: step.accent, width: 1.5),
                    ),
                    child: Icon(step.icon, color: step.accent, size: 22),
                  ),
                  SizedBox(width: ResponsiveUtils.width(context, 10)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: step.title,
                          fontSize: ResponsiveUtils.fontSize(context, 15.5),
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentGold,
                        ),
                        AppText(
                          text: step.subtitle,
                          fontSize: ResponsiveUtils.fontSize(context, 10.5),
                          color: Colors.white70,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _finish(),
                    child: AppText(
                      text: 'Skip',
                      fontSize: ResponsiveUtils.fontSize(context, 11),
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Divider(
                color: AppColors.accentGold.withValues(alpha: 0.35),
                height: 14,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final point in step.points)
                        Container(
                          margin: const EdgeInsets.only(bottom: 7),
                          padding: ResponsiveUtils.paddingSymmetric(
                            context,
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: step.accent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: AppText(
                                  text: point,
                                  fontSize:
                                      ResponsiveUtils.fontSize(context, 11.2),
                                  color: Colors.white.withValues(alpha: 0.95),
                                  height: 1.28,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 4),
                      Container(
                        padding: ResponsiveUtils.paddingSymmetric(
                          context,
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentGold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: AppColors.accentGold.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.lightbulb_rounded,
                              size: 16,
                              color: AppColors.buttonGoldLight,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: AppText(
                                text: step.tip,
                                fontSize:
                                    ResponsiveUtils.fontSize(context, 10.6),
                                fontWeight: FontWeight.w600,
                                color: AppColors.buttonGoldLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: ResponsiveUtils.height(context, 10)),
              Row(
                children: [
                  Row(
                    children: List.generate(_steps.length, (i) {
                      final active = i == _pageIndex;
                      return Container(
                        width: active ? 18 : 7,
                        height: 7,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: BoxDecoration(
                          color:
                              active ? AppColors.accentGold : Colors.white24,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  if (_pageIndex > 0) ...[
                    AppPaintedButton(
                      height: ResponsiveUtils.height(context, 36),
                      width: ResponsiveUtils.width(context, 86),
                      onPressed: () => setState(() => _pageIndex--),
                      child: AppText(
                        text: 'Back',
                        fontSize: ResponsiveUtils.fontSize(context, 11.5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 8)),
                  ],
                  if (!isLast)
                    AppPaintedButton(
                      height: ResponsiveUtils.height(context, 36),
                      width: ResponsiveUtils.width(context, 110),
                      backgroundColors: AppColors.paintedGoldBackgroundColor,
                      onPressed: () => setState(() => _pageIndex++),
                      child: AppText(
                        text: 'Next (${_pageIndex + 1}/${_steps.length})',
                        fontSize: ResponsiveUtils.fontSize(context, 11.5),
                        fontWeight: FontWeight.bold,
                        color: AppColors.textOnParchment,
                      ),
                    )
                  else ...[
                    AppPaintedButton(
                      height: ResponsiveUtils.height(context, 36),
                      width: ResponsiveUtils.width(context, 150),
                      onPressed: () => _finish(openLibrary: true),
                      child: AppText(
                        text: 'Open Study Library',
                        fontSize: ResponsiveUtils.fontSize(context, 11),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 8)),
                    AppPaintedButton(
                      height: ResponsiveUtils.height(context, 36),
                      width: ResponsiveUtils.width(context, 125),
                      backgroundColors: AppColors.paintedGoldBackgroundColor,
                      onPressed: () => _finish(),
                      child: AppText(
                        text: 'Start Playing!',
                        fontSize: ResponsiveUtils.fontSize(context, 11.5),
                        fontWeight: FontWeight.bold,
                        color: AppColors.textOnParchment,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
