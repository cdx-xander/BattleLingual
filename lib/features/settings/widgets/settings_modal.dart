import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Opens the Settings modal window.
///
/// In the Lobby (`inGame: false`), shows only audio settings and the looping
/// lobby track selector. In Gameplay (`inGame: true`), also shows Restart,
/// Library, and Lobby buttons.
Future<void> showSettingsModal(
  BuildContext context, {
  bool inGame = false,
  VoidCallback? onRestartPressed,
  VoidCallback? onLibraryPressed,
  VoidCallback? onLobbyPressed,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    builder: (dialogContext) {
      return SettingsModal(
        inGame: inGame,
        onRestartPressed: onRestartPressed,
        onLibraryPressed: onLibraryPressed,
        onLobbyPressed: onLobbyPressed,
      );
    },
  );
}

class SettingsModal extends StatelessWidget {
  final bool inGame;
  final VoidCallback? onRestartPressed;
  final VoidCallback? onLibraryPressed;
  final VoidCallback? onLobbyPressed;

  const SettingsModal({
    super.key,
    this.inGame = false,
    this.onRestartPressed,
    this.onLibraryPressed,
    this.onLobbyPressed,
  });

  @override
  Widget build(BuildContext context) {
    final audio = AudioService.instance;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 36,
        vertical: 16,
      ),
      child: AnimatedBuilder(
        animation: audio,
        builder: (context, _) {
          return AppPaintedPanel(
            width: ResponsiveUtils.width(context, 710),
            height: ResponsiveUtils.height(context, inGame ? 344 : 294),
            cornerLength: ResponsiveUtils.scale(context, 16),
            borderWidth: ResponsiveUtils.scale(context, 3),
            padding: ResponsiveUtils.paddingAll(context, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // MODAL HEADER
                Row(
                  children: [
                    Image.asset(
                      AssetPaths.settingsButton,
                      height: ResponsiveUtils.height(context, 22),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 8)),
                    AppText(
                      text: 'SETTINGS',
                      fontSize: ResponsiveUtils.fontSize(context, 16.5),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.3,
                      color: AppColors.accentGold,
                    ),
                    const Spacer(),
                    AppPaintedButton(
                      key: const ValueKey('settings_close'),
                      width: ResponsiveUtils.scale(context, 30),
                      height: ResponsiveUtils.scale(context, 30),
                      cornerLength: ResponsiveUtils.scale(context, 7),
                      borderWidth: ResponsiveUtils.scale(context, 1.8),
                      padding: EdgeInsets.zero,
                      backgroundColors: const [
                        AppColors.error,
                        AppColors.backgroundDark,
                      ],
                      onPressed: () => Navigator.of(context).pop(),
                      child: Icon(
                        Icons.close_rounded,
                        color: AppColors.textPrimary,
                        size: ResponsiveUtils.scale(context, 17),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: ResponsiveUtils.height(context, 8)),

                // AUDIO SETTINGS BODY
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // LEFT: SFX, LOBBY BGM, GAME AMBIENCE
                      SizedBox(
                        width: ResponsiveUtils.width(context, 330),
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              _AudioControlCard(
                                icon: Icons.touch_app_rounded,
                                title: 'Sound Effects (SFX)',
                                subtitle: 'Button clicks & hero switches',
                                enabled: audio.sfxEnabled,
                                volume: audio.sfxVolume,
                                onToggle: (value) {
                                  audio.setSfxEnabled(value);
                                  if (value) audio.playSelect();
                                },
                                onVolumeChanged: audio.setSfxVolume,
                              ),
                              SizedBox(
                                height: ResponsiveUtils.height(context, 6),
                              ),
                              _AudioControlCard(
                                icon: Icons.music_note_rounded,
                                title: 'Lobby Music',
                                subtitle: 'Looping lobby soundtrack',
                                enabled: audio.bgmEnabled,
                                volume: audio.bgmVolume,
                                onToggle: (value) {
                                  audio.playSelect();
                                  audio.setBgmEnabled(value);
                                },
                                onVolumeChanged: audio.setBgmVolume,
                              ),
                              SizedBox(
                                height: ResponsiveUtils.height(context, 6),
                              ),
                              _AudioControlCard(
                                icon: Icons.forest_rounded,
                                title: 'Game Ambience',
                                subtitle: 'Forest Ambience in battle',
                                enabled: audio.gameplayAmbienceEnabled,
                                volume: audio.gameplayAmbienceVolume,
                                onToggle: (value) {
                                  audio.playSelect();
                                  audio.setGameplayAmbienceEnabled(value);
                                },
                                onVolumeChanged: audio.setGameplayAmbienceVolume,
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(width: ResponsiveUtils.width(context, 10)),

                      // RIGHT: LOBBY MUSIC LOOP PLAYLIST
                      Expanded(
                        child: AppPaintedPanel(
                          cornerLength: ResponsiveUtils.scale(context, 12),
                          borderWidth: ResponsiveUtils.scale(context, 2),
                          backgroundColors: const [
                            AppColors.backgroundDark,
                            AppColors.buttonBlueDark,
                          ],
                          shadowBlur: 3,
                          shadowOffset: const Offset(0, 2),
                          padding: ResponsiveUtils.paddingAll(context, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.queue_music_rounded,
                                    color: AppColors.accentGold,
                                    size: ResponsiveUtils.scale(context, 16),
                                  ),
                                  SizedBox(
                                    width: ResponsiveUtils.width(context, 6),
                                  ),
                                  Expanded(
                                    child: AppText(
                                      text: 'LOBBY MUSIC LOOP',
                                      fontSize:
                                          ResponsiveUtils.fontSize(context, 12),
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.accentGold,
                                    ),
                                  ),
                                  AppText(
                                    text:
                                        '${audio.enabledLobbyTracks.length}/${AudioService.lobbyTracks.length}',
                                    fontSize:
                                        ResponsiveUtils.fontSize(context, 10),
                                    color: AppColors.highlightCyan,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ],
                              ),
                              SizedBox(
                                height: ResponsiveUtils.height(context, 3),
                              ),
                              AppText(
                                text:
                                    'Uncheck a song to skip it in the loop, or tap Play.',
                                fontSize:
                                    ResponsiveUtils.fontSize(context, 9),
                                color: AppColors.textPrimary
                                    .withValues(alpha: 0.8),
                              ),
                              SizedBox(
                                height: ResponsiveUtils.height(context, 6),
                              ),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: AudioService.lobbyTracks.length,
                                  separatorBuilder: (_, _) => SizedBox(
                                    height: ResponsiveUtils.height(context, 5),
                                  ),
                                  itemBuilder: (context, index) {
                                    final track =
                                        AudioService.lobbyTracks[index];
                                    final isChecked =
                                        audio.isTrackEnabled(track.id);
                                    final isCurrent =
                                        audio.currentLobbyTrackId == track.id &&
                                            audio.bgmEnabled &&
                                            isChecked;

                                    return _LobbyTrackTile(
                                      track: track,
                                      isChecked: isChecked,
                                      isCurrent: isCurrent,
                                      onCheckedChanged: (val) {
                                        audio.playSelect();
                                        audio.setTrackEnabled(
                                          track.id,
                                          val ?? false,
                                        );
                                      },
                                      onSelectPressed: () =>
                                          audio.selectLobbyTrack(track.id),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // IN-GAME ACTION BUTTONS (RESTART, LIBRARY, LOBBY)
                if (inGame) ...[
                  SizedBox(height: ResponsiveUtils.height(context, 8)),
                  Row(
                    children: [
                      Expanded(
                        child: _InGameActionButton(
                          icon: Icons.refresh_rounded,
                          label: 'RESTART',
                          backgroundColors:
                              AppColors.paintedGoldBackgroundColor,
                          textColor: AppColors.textOnParchment,
                          onPressed: () {
                            Navigator.of(context).pop();
                            onRestartPressed?.call();
                          },
                        ),
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 10)),
                      Expanded(
                        child: _InGameActionButton(
                          icon: Icons.menu_book_rounded,
                          label: 'LIBRARY',
                          textColor: AppColors.textPrimary,
                          onPressed: () {
                            Navigator.of(context).pop();
                            onLibraryPressed?.call();
                          },
                        ),
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 10)),
                      Expanded(
                        child: _InGameActionButton(
                          icon: Icons.home_rounded,
                          label: 'LOBBY',
                          backgroundColors: const [
                            AppColors.error,
                            AppColors.backgroundDark,
                          ],
                          textColor: AppColors.textPrimary,
                          onPressed: () {
                            Navigator.of(context).pop();
                            onLobbyPressed?.call();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InGameActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<Color>? backgroundColors;
  final Color textColor;
  final VoidCallback onPressed;

  const _InGameActionButton({
    required this.icon,
    required this.label,
    this.backgroundColors,
    required this.textColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedButton(
      height: ResponsiveUtils.height(context, 36),
      cornerLength: ResponsiveUtils.scale(context, 9),
      borderWidth: ResponsiveUtils.scale(context, 2),
      padding: EdgeInsets.zero,
      backgroundColors: backgroundColors,
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: textColor,
            size: ResponsiveUtils.scale(context, 16),
          ),
          SizedBox(width: ResponsiveUtils.width(context, 6)),
          AppText(
            text: label,
            fontSize: ResponsiveUtils.fontSize(context, 12),
            fontWeight: FontWeight.bold,
            color: textColor,
            letterSpacing: 0.9,
          ),
        ],
      ),
    );
  }
}

class _AudioControlCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final double volume;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onVolumeChanged;

  const _AudioControlCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.volume,
    required this.onToggle,
    required this.onVolumeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (volume * 100).round();

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 10),
      borderWidth: ResponsiveUtils.scale(context, 1.8),
      backgroundColors: const [
        AppColors.backgroundDark,
        AppColors.buttonBlueDark,
      ],
      shadowBlur: 3,
      shadowOffset: const Offset(0, 2),
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 8,
        vertical: 4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: enabled ? AppColors.accentGold : Colors.grey,
                size: ResponsiveUtils.scale(context, 16),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: title,
                      fontSize: ResponsiveUtils.fontSize(context, 10.5),
                      fontWeight: FontWeight.bold,
                    ),
                    AppText(
                      text: subtitle,
                      fontSize: ResponsiveUtils.fontSize(context, 8.5),
                      color: AppColors.textPrimary.withValues(alpha: 0.75),
                    ),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.8,
                child: Switch(
                  value: enabled,
                  activeThumbColor: AppColors.accentGold,
                  onChanged: onToggle,
                ),
              ),
            ],
          ),
          SizedBox(
            height: ResponsiveUtils.height(context, 22),
            child: Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.5,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 10,
                      ),
                    ),
                    child: Slider(
                      value: volume,
                      min: 0.0,
                      max: 1.0,
                      activeColor:
                          enabled ? AppColors.accentGold : AppColors.statsBg,
                      inactiveColor: AppColors.statsBg,
                      onChanged: enabled ? onVolumeChanged : null,
                    ),
                  ),
                ),
                SizedBox(
                  width: ResponsiveUtils.width(context, 34),
                  child: AppText(
                    text: enabled ? '$percent%' : 'OFF',
                    fontSize: ResponsiveUtils.fontSize(context, 9.5),
                    fontWeight: FontWeight.bold,
                    textAlign: TextAlign.right,
                    color: enabled ? AppColors.accentGold : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LobbyTrackTile extends StatelessWidget {
  final BgmTrack track;
  final bool isChecked;
  final bool isCurrent;
  final ValueChanged<bool?> onCheckedChanged;
  final VoidCallback onSelectPressed;

  const _LobbyTrackTile({
    required this.track,
    required this.isChecked,
    required this.isCurrent,
    required this.onCheckedChanged,
    required this.onSelectPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 9),
      borderWidth: ResponsiveUtils.scale(context, isCurrent ? 2.0 : 1.5),
      backgroundColors: isCurrent
          ? const [AppColors.backgroundMid, AppColors.buttonBlueDark]
          : const [AppColors.backgroundDark, AppColors.buttonBlueDark],
      borderColors: isCurrent
          ? const [
              AppColors.accentGold,
              AppColors.buttonGoldLight,
              AppColors.accentGold,
            ]
          : null,
      shadowBlur: 2,
      shadowOffset: const Offset(0, 1.5),
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 6,
        vertical: 4,
      ),
      child: Row(
        children: [
          Checkbox(
            value: isChecked,
            visualDensity: VisualDensity.compact,
            activeColor: AppColors.accentGold,
            checkColor: AppColors.textOnParchment,
            side: const BorderSide(color: AppColors.accentGold, width: 1.5),
            onChanged: onCheckedChanged,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: track.title,
                  fontSize: ResponsiveUtils.fontSize(context, 11),
                  fontWeight: FontWeight.bold,
                  color: isCurrent
                      ? AppColors.accentGold
                      : AppColors.textPrimary,
                ),
                AppText(
                  text: track.subtitle,
                  fontSize: ResponsiveUtils.fontSize(context, 8.5),
                  color: AppColors.textPrimary.withValues(alpha: 0.75),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: ResponsiveUtils.width(context, 6)),
          AppPaintedButton(
            width: ResponsiveUtils.width(context, 68),
            height: ResponsiveUtils.height(context, 26),
            cornerLength: ResponsiveUtils.scale(context, 6),
            borderWidth: ResponsiveUtils.scale(context, 1.5),
            padding: EdgeInsets.zero,
            backgroundColors: isCurrent
                ? const [AppColors.success, AppColors.backgroundDark]
                : AppColors.paintedGoldBackgroundColor,
            onPressed: onSelectPressed,
            child: AppText(
              text: isCurrent ? 'PLAYING' : 'PLAY',
              fontSize: ResponsiveUtils.fontSize(context, 9.5),
              fontWeight: FontWeight.bold,
              color: isCurrent
                  ? AppColors.textPrimary
                  : AppColors.textOnParchment,
            ),
          ),
        ],
      ),
    );
  }
}
