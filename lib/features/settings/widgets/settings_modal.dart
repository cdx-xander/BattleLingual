import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_reward_strip.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/tutorial/widgets/interactive_tutorial_modal.dart';
import 'package:flutter/material.dart';

/// Opens the Settings modal window.
///
/// In the Lobby (`inGame: false`), shows audio controls and the looping lobby
/// track selector. In Gameplay (`inGame: true`), shows only Game Ambience and
/// SFX controls, current battle session details, and asset action buttons for
/// Restart and Lobby.
Future<void> showSettingsModal(
  BuildContext context, {
  bool inGame = false,
  String? mapName,
  String? topicName,
  String? topicSpanishTitle,
  int monstersDefeated = 0,
  int totalMonsters = 0,
  int coinsEarned = 0,
  int gemsEarned = 0,
  int expEarned = 0,
  int totalSessionReward = 0,
  int totalSessionGems = 0,
  int totalSessionExp = 0,
  VoidCallback? onRestartPressed,
  VoidCallback? onLobbyPressed,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    builder: (dialogContext) {
      return SettingsModal(
        inGame: inGame,
        mapName: mapName,
        topicName: topicName,
        topicSpanishTitle: topicSpanishTitle,
        monstersDefeated: monstersDefeated,
        totalMonsters: totalMonsters,
        coinsEarned: coinsEarned,
        gemsEarned: gemsEarned,
        expEarned: expEarned,
        totalSessionReward: totalSessionReward,
        totalSessionGems: totalSessionGems,
        totalSessionExp: totalSessionExp,
        onRestartPressed: onRestartPressed,
        onLobbyPressed: onLobbyPressed,
      );
    },
  );
}

class SettingsModal extends StatelessWidget {
  final bool inGame;
  final String? mapName;
  final String? topicName;
  final String? topicSpanishTitle;
  final int monstersDefeated;
  final int totalMonsters;
  final int coinsEarned;
  final int gemsEarned;
  final int expEarned;
  final int totalSessionReward;
  final int totalSessionGems;
  final int totalSessionExp;
  final VoidCallback? onRestartPressed;
  final VoidCallback? onLobbyPressed;

  const SettingsModal({
    super.key,
    this.inGame = false,
    this.mapName,
    this.topicName,
    this.topicSpanishTitle,
    this.monstersDefeated = 0,
    this.totalMonsters = 0,
    this.coinsEarned = 0,
    this.gemsEarned = 0,
    this.expEarned = 0,
    this.totalSessionReward = 0,
    this.totalSessionGems = 0,
    this.totalSessionExp = 0,
    this.onRestartPressed,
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
                      height: ResponsiveUtils.scale(context, 30),
                      cornerLength: ResponsiveUtils.scale(context, 7),
                      borderWidth: ResponsiveUtils.scale(context, 1.8),
                      padding: ResponsiveUtils.paddingSymmetric(
                        context,
                        horizontal: 10,
                        vertical: 2,
                      ),
                      backgroundColors: AppColors.paintedGoldBackgroundColor,
                      onPressed: () {
                        Navigator.of(context).pop();
                        showInteractiveTutorialModal(
                          context,
                          markCompletedOnClose: false,
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.help_outline_rounded,
                            size: ResponsiveUtils.scale(context, 14),
                            color: AppColors.textOnParchment,
                          ),
                          const SizedBox(width: 4),
                          AppText(
                            text: 'How to Play',
                            fontSize: ResponsiveUtils.fontSize(context, 10.5),
                            fontWeight: FontWeight.bold,
                            color: AppColors.textOnParchment,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 8)),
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
                      // LEFT: AUDIO CONTROLS
                      SizedBox(
                        width: ResponsiveUtils.width(context, 326),
                        child: SingleChildScrollView(
                          child: Column(
                            children: inGame
                                ? [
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
                                      onVolumeChanged:
                                          audio.setGameplayAmbienceVolume,
                                    ),
                                    SizedBox(
                                      height: ResponsiveUtils.height(context, 8),
                                    ),
                                    _AudioControlCard(
                                      icon: Icons.touch_app_rounded,
                                      title: 'Sound Effects (SFX)',
                                      subtitle: 'Button clicks & battle SFX',
                                      enabled: audio.sfxEnabled,
                                      volume: audio.sfxVolume,
                                      onToggle: (value) {
                                        audio.setSfxEnabled(value);
                                        if (value) audio.playSelect();
                                      },
                                      onVolumeChanged: audio.setSfxVolume,
                                    ),
                                  ]
                                : [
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
                                      onVolumeChanged:
                                          audio.setGameplayAmbienceVolume,
                                    ),
                                  ],
                          ),
                        ),
                      ),

                      SizedBox(width: ResponsiveUtils.width(context, 10)),

                      // RIGHT: CURRENT BATTLE INFO (IN-GAME) OR LOBBY TRACKS (LOBBY)
                      Expanded(
                        child: inGame
                            ? _CurrentBattleInfoPanel(
                                mapName: mapName ?? 'Battle Map',
                                topicName: topicName ?? 'Vocabulary',
                                topicSpanishTitle: topicSpanishTitle,
                                monstersDefeated: monstersDefeated,
                                totalMonsters: totalMonsters,
                                coinsEarned: coinsEarned,
                                gemsEarned: gemsEarned,
                                expEarned: expEarned,
                                totalSessionReward: totalSessionReward,
                                totalSessionGems: totalSessionGems,
                                totalSessionExp: totalSessionExp,
                              )
                            : _LobbyMusicLoopPanel(audio: audio),
                      ),
                    ],
                  ),
                ),

                // IN-GAME ASSET ACTION BUTTONS (RESTART, LOBBY)
                if (inGame) ...[
                  SizedBox(height: ResponsiveUtils.height(context, 10)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppImageButton(
                        key: const ValueKey('settings_restart_btn'),
                        imagePath: AssetPaths.retryButton,
                        height: ResponsiveUtils.height(context, 42),
                        onPressed: () {
                          Navigator.of(context).pop();
                          onRestartPressed?.call();
                        },
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 28)),
                      AppImageButton(
                        key: const ValueKey('settings_lobby_btn'),
                        imagePath: AssetPaths.lobbyButton,
                        height: ResponsiveUtils.height(context, 42),
                        onPressed: () {
                          Navigator.of(context).pop();
                          onLobbyPressed?.call();
                        },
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

class _LobbyMusicLoopPanel extends StatelessWidget {
  final AudioService audio;

  const _LobbyMusicLoopPanel({required this.audio});

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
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
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              Expanded(
                child: AppText(
                  text: 'LOBBY MUSIC LOOP',
                  fontSize: ResponsiveUtils.fontSize(context, 12),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                ),
              ),
              AppText(
                text:
                    '${audio.enabledLobbyTracks.length}/${AudioService.lobbyTracks.length}',
                fontSize: ResponsiveUtils.fontSize(context, 10),
                color: AppColors.highlightCyan,
                fontWeight: FontWeight.bold,
              ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 3)),
          AppText(
            text: 'Uncheck a song to skip it in the loop, or tap Play.',
            fontSize: ResponsiveUtils.fontSize(context, 9),
            color: AppColors.textPrimary.withValues(alpha: 0.8),
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          Expanded(
            child: ListView.separated(
              itemCount: AudioService.lobbyTracks.length,
              separatorBuilder: (_, _) =>
                  SizedBox(height: ResponsiveUtils.height(context, 5)),
              itemBuilder: (context, index) {
                final track = AudioService.lobbyTracks[index];
                final isChecked = audio.isTrackEnabled(track.id);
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
                    audio.setTrackEnabled(track.id, val ?? false);
                  },
                  onSelectPressed: () => audio.selectLobbyTrack(track.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentBattleInfoPanel extends StatelessWidget {
  final String mapName;
  final String topicName;
  final String? topicSpanishTitle;
  final int monstersDefeated;
  final int totalMonsters;
  final int coinsEarned;
  final int gemsEarned;
  final int expEarned;
  final int totalSessionReward;
  final int totalSessionGems;
  final int totalSessionExp;

  const _CurrentBattleInfoPanel({
    required this.mapName,
    required this.topicName,
    this.topicSpanishTitle,
    required this.monstersDefeated,
    required this.totalMonsters,
    required this.coinsEarned,
    required this.gemsEarned,
    required this.expEarned,
    required this.totalSessionReward,
    required this.totalSessionGems,
    required this.totalSessionExp,
  });

  @override
  Widget build(BuildContext context) {
    final topicDisplay =
        topicSpanishTitle != null && topicSpanishTitle!.isNotEmpty
            ? '$topicName ($topicSpanishTitle)'
            : topicName;

    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 12),
      borderWidth: ResponsiveUtils.scale(context, 2),
      backgroundColors: const [
        AppColors.backgroundDark,
        AppColors.buttonBlueDark,
      ],
      shadowBlur: 3,
      shadowOffset: const Offset(0, 2),
      padding: ResponsiveUtils.paddingAll(context, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.map_rounded,
                color: AppColors.accentGold,
                size: ResponsiveUtils.scale(context, 16),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              Expanded(
                child: AppText(
                  text: 'CURRENT SESSION',
                  fontSize: ResponsiveUtils.fontSize(context, 12),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                ),
              ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          _InfoStatRow(
            icon: Icons.terrain_rounded,
            label: 'Map',
            value: mapName,
            valueColor: AppColors.highlightCyan,
          ),
          SizedBox(height: ResponsiveUtils.height(context, 5)),
          _InfoStatRow(
            icon: Icons.menu_book_rounded,
            label: 'Topic',
            value: topicDisplay,
            valueColor: AppColors.textPrimary,
          ),
          SizedBox(height: ResponsiveUtils.height(context, 5)),
          _InfoStatRow(
            icon: Icons.dangerous_rounded,
            label: 'Monsters Killed',
            value: '$monstersDefeated / $totalMonsters',
            valueColor: AppColors.accentGold,
          ),
          const Spacer(),
          AppPaintedPanel(
            cornerLength: ResponsiveUtils.scale(context, 8),
            borderWidth: ResponsiveUtils.scale(context, 1.5),
            backgroundColors: const [
              AppColors.buttonBlueMid,
              AppColors.backgroundDark,
            ],
            shadowBlur: 2,
            shadowOffset: const Offset(0, 1.5),
            padding: ResponsiveUtils.paddingSymmetric(
              context,
              horizontal: 8,
              vertical: 6,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppText(
                      text: 'Completion Rewards',
                      fontSize: ResponsiveUtils.fontSize(context, 9.5),
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary.withValues(alpha: 0.88),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 6)),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: AppText(
                          text:
                              'Earned: +$coinsEarned / +$gemsEarned / +$expEarned',
                          fontSize: ResponsiveUtils.fontSize(context, 8.5),
                          fontWeight: FontWeight.bold,
                          color: AppColors.highlightCyan,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveUtils.height(context, 5)),
                AppRewardStrip(
                  coins: totalSessionReward,
                  gems: totalSessionGems,
                  exp: totalSessionExp,
                  iconSize: 16,
                  fontSize: 11.5,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoStatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  const _InfoStatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(ResponsiveUtils.scale(context, 6)),
        border: Border.all(
          color: AppColors.buttonGoldDark.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.accentGold,
            size: ResponsiveUtils.scale(context, 14),
          ),
          SizedBox(width: ResponsiveUtils.width(context, 6)),
          AppText(
            text: '$label:',
            fontSize: ResponsiveUtils.fontSize(context, 10),
            color: AppColors.textPrimary.withValues(alpha: 0.78),
          ),
          SizedBox(width: ResponsiveUtils.width(context, 6)),
          Expanded(
            child: AppText(
              text: value,
              textAlign: TextAlign.right,
              fontSize: ResponsiveUtils.fontSize(context, 10.5),
              fontWeight: FontWeight.bold,
              color: valueColor,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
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
