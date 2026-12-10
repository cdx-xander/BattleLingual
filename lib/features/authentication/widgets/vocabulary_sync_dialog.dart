import 'dart:async';

import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Shows real-time download progress while saving verified lessons and words
/// onto the player's phone so they can also study and play offline.
Future<void> showVocabularySyncDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _VocabularySyncDialog(),
  );
}

class _VocabularySyncDialog extends StatefulWidget {
  const _VocabularySyncDialog();

  @override
  State<_VocabularySyncDialog> createState() => _VocabularySyncDialogState();
}

class _VocabularySyncDialogState extends State<_VocabularySyncDialog> {
  double _progress = 0.08;
  String _status = 'Preparing your Spanish lessons...';
  int _topicsCount = 0;
  int _wordsCount = 0;

  @override
  void initState() {
    super.initState();
    _runSync();
  }

  Future<void> _runSync() async {
    final result = await GameStateService.instance.syncVocabularyFromCloud(
      onProgress: (update) {
        if (!mounted) return;
        setState(() {
          _progress = update.progress;
          _status = update.status;
          _topicsCount = update.downloadedTopics;
          _wordsCount = update.downloadedWords;
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _progress = result.progress;
      _status = result.status;
      _topicsCount = result.downloadedTopics;
      _wordsCount = result.downloadedWords;
    });

    await Future.delayed(const Duration(milliseconds: 450));
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: ResponsiveUtils.paddingSymmetric(
          context,
          horizontal: 36,
          vertical: 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: ResponsiveUtils.width(context, 440),
          ),
          child: AppPaintedPanel(
            padding: ResponsiveUtils.paddingAll(context, 18),
            borderWidth: 3.2,
            cornerLength: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cloud_download_rounded,
                      color: AppColors.accentGold,
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 8)),
                    AppText(
                      text: 'Syncing Verified Lessons',
                      fontSize: ResponsiveUtils.fontSize(context, 16),
                      fontWeight: FontWeight.bold,
                      color: AppColors.accentGold,
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveUtils.height(context, 8)),
                AppText(
                  text: _status,
                  fontSize: ResponsiveUtils.fontSize(context, 11.5),
                  color: Colors.white.withValues(alpha: 0.92),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: ResponsiveUtils.height(context, 12)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: _progress.clamp(0.0, 1.0),
                    minHeight: 11,
                    backgroundColor: Colors.black38,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.accentGold,
                    ),
                  ),
                ),
                SizedBox(height: ResponsiveUtils.height(context, 8)),
                AppText(
                  text:
                      '${(_progress * 100).round()}%  •  $_topicsCount topics  •  $_wordsCount words ready on your phone',
                  fontSize: ResponsiveUtils.fontSize(context, 10.5),
                  color: AppColors.buttonGoldLight,
                  fontWeight: FontWeight.bold,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
