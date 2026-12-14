import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:flutter/widgets.dart';

/// Identifies which screen music context is currently active.
enum AudioContextMode {
  none,
  lobby,
  gameplay,
}

/// Metadata for a selectable background music track.
class BgmTrack {
  final String id;
  final String title;
  final String subtitle;
  final String assetPath;

  const BgmTrack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetPath,
  });
}

/// Abstraction over audio playback so unit/widget tests can verify calls cleanly.
abstract class AudioBackend {
  Stream<void> get onBgmComplete;
  Future<void> playBgm(String assetPath, {required double volume, required bool loop});
  Future<void> setBgmVolume(double volume);
  Future<void> pauseBgm();
  Future<bool> resumeBgm();
  Future<void> stopBgm();
  Future<void> playSfx(String assetPath, {required double volume});
  Future<void> preloadSfx(List<String> assetPaths);
}

class _AudioplayersBackend implements AudioBackend {
  static final AudioContext _bgmAudioContext = AudioContext(
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.gain,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  static final AudioContext _sfxAudioContext = AudioContext(
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  // Fanfare WAVs (> 500 KB) exceed Android SoundPool's 1 MB decoded buffer cap,
  // so they play through dedicated non-focus MediaPlayer slots instead.
  static const Set<String> _fanfareAssets = {
    AssetPaths.sfxVictory,
    AssetPaths.sfxGameOver,
    AssetPaths.sfxUpgrade,
    AssetPaths.sfxPlusHp,
  };

  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmContextApplied = false;

  final Map<String, List<AudioPlayer>> _shortSfxSlots = {};
  final Map<String, int> _shortSfxCursor = {};
  final Map<String, Future<void>> _preloadInFlight = {};

  final List<AudioPlayer> _fanfarePlayers =
      List.generate(2, (_) => AudioPlayer());
  final List<bool> _fanfareContextApplied = [false, false];
  final List<String?> _fanfareLoadedPath = [null, null];
  int _fanfareCursor = 0;

  @override
  Stream<void> get onBgmComplete => _bgmPlayer.onPlayerComplete;

  String _stripAssetsPrefix(String path) =>
      path.startsWith('assets/') ? path.substring('assets/'.length) : path;

  @override
  Future<void> playBgm(
    String assetPath, {
    required double volume,
    required bool loop,
  }) async {
    try {
      if (!_bgmContextApplied) {
        await _bgmPlayer.setAudioContext(_bgmAudioContext);
        _bgmContextApplied = true;
      }
      await _bgmPlayer.stop();
      await _bgmPlayer.setReleaseMode(
        loop ? ReleaseMode.loop : ReleaseMode.release,
      );
      await _bgmPlayer.setVolume(volume.clamp(0.0, 1.0));
      await _bgmPlayer.play(
        AssetSource(_stripAssetsPrefix(assetPath)),
        ctx: _bgmAudioContext,
      );
    } catch (_) {
      // Ignore platform audio errors on unsupported environments.
    }
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    try {
      await _bgmPlayer.setVolume(volume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  @override
  Future<void> pauseBgm() async {
    try {
      if (_bgmPlayer.state == PlayerState.playing) {
        await _bgmPlayer.pause();
      }
    } catch (_) {}
  }

  @override
  Future<bool> resumeBgm() async {
    try {
      if (_bgmPlayer.state == PlayerState.paused) {
        await _bgmPlayer.resume();
        return true;
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  Future<AudioPlayer> _createPreparedLowLatencySlot(String assetPath) async {
    final player = AudioPlayer();
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setAudioContext(_sfxAudioContext);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource(_stripAssetsPrefix(assetPath)));
    return player;
  }

  Future<void> _ensureShortSlotsPreloaded(String assetPath) {
    final existingSlots = _shortSfxSlots[assetPath];
    if (existingSlots != null && existingSlots.isNotEmpty) {
      return Future<void>.value();
    }
    final pending = _preloadInFlight[assetPath];
    if (pending != null) return pending;

    final future = () async {
      try {
        // Keep one primary SoundPool slot ready immediately and a second slot
        // sharing the already-cached native SoundPool sample for overlapping hits.
        final primary = await _createPreparedLowLatencySlot(assetPath);
        final secondary = await _createPreparedLowLatencySlot(assetPath);
        _shortSfxSlots[assetPath] = [primary, secondary];
        _shortSfxCursor[assetPath] = 0;
      } catch (_) {
        // Ignore platform errors on unsupported environments.
      } finally {
        _preloadInFlight.remove(assetPath);
      }
    }();
    _preloadInFlight[assetPath] = future;
    return future;
  }

  @override
  Future<void> preloadSfx(List<String> assetPaths) async {
    for (final path in assetPaths) {
      if (_fanfareAssets.contains(path)) continue;
      await _ensureShortSlotsPreloaded(path);
    }
  }

  @override
  Future<void> playSfx(String assetPath, {required double volume}) async {
    final clampedVol = volume.clamp(0.0, 1.0);
    if (_fanfareAssets.contains(assetPath)) {
      await _playFanfareSfx(assetPath, clampedVol);
      return;
    }

    try {
      await _ensureShortSlotsPreloaded(assetPath);
      final slots = _shortSfxSlots[assetPath];
      if (slots == null || slots.isEmpty) return;

      final cursor = _shortSfxCursor[assetPath] ?? 0;
      _shortSfxCursor[assetPath] = (cursor + 1) % slots.length;
      final player = slots[cursor];

      if (player.state != PlayerState.stopped) {
        await player.stop();
      }
      await player.setVolume(clampedVol);
      await player.resume();
    } catch (_) {}
  }

  Future<void> _playFanfareSfx(String assetPath, double volume) async {
    try {
      final slot = _fanfareCursor;
      _fanfareCursor = (_fanfareCursor + 1) % _fanfarePlayers.length;
      final player = _fanfarePlayers[slot];

      if (!_fanfareContextApplied[slot]) {
        await player.setPlayerMode(PlayerMode.mediaPlayer);
        await player.setAudioContext(_sfxAudioContext);
        await player.setReleaseMode(ReleaseMode.stop);
        _fanfareContextApplied[slot] = true;
      }
      if (player.state != PlayerState.stopped) {
        await player.stop();
      }
      final rel = _stripAssetsPrefix(assetPath);
      if (_fanfareLoadedPath[slot] != rel) {
        await player.setSource(AssetSource(rel));
        _fanfareLoadedPath[slot] = rel;
      }
      await player.setVolume(volume);
      await player.resume();
    } catch (_) {}
  }
}

class _NoopAudioBackend implements AudioBackend {
  @override
  Stream<void> get onBgmComplete => const Stream<void>.empty();

  @override
  Future<void> playBgm(
    String assetPath, {
    required double volume,
    required bool loop,
  }) async {}

  @override
  Future<void> setBgmVolume(double volume) async {}

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<bool> resumeBgm() async => false;

  @override
  Future<void> stopBgm() async {}

  @override
  Future<void> playSfx(String assetPath, {required double volume}) async {}

  @override
  Future<void> preloadSfx(List<String> assetPaths) async {}
}

/// Manages game SFX, sequential numbered SFX cycles, Lobby BGM playlist,
/// and biome-specific gameplay ambience (`Forest_Ambience`, `magical`, `ObservingTheStar`).
class AudioService extends ChangeNotifier {
  static final AudioService instance = AudioService._();

  static const List<BgmTrack> lobbyTracks = [
    BgmTrack(
      id: 'new_sunrise',
      title: 'New Sunrise',
      subtitle: 'Warm dawn adventure melody',
      assetPath: AssetPaths.musicNewSunrise,
    ),
    BgmTrack(
      id: 'town_theme',
      title: 'Town Theme',
      subtitle: 'Cozy kingdom square theme',
      assetPath: AssetPaths.musicTownTheme,
    ),
    BgmTrack(
      id: 'tad_unexplored',
      title: 'Tad Unexplored',
      subtitle: 'Mystic exploration theme',
      assetPath: AssetPaths.musicTadUnexplored,
    ),
  ];

  AudioBackend? _backend;
  StreamSubscription<void>? _completeSub;

  AudioContextMode _mode = AudioContextMode.none;
  bool _sfxEnabled = true;
  double _sfxVolume = 1.0;

  bool _bgmEnabled = true;
  double _bgmVolume = 0.65;

  bool _gameplayAmbienceEnabled = true;
  double _gameplayAmbienceVolume = 0.70;

  final Set<String> _enabledTrackIds = {
    'new_sunrise',
    'town_theme',
    'tad_unexplored',
  };
  String _currentLobbyTrackId = 'new_sunrise';
  String _currentGameplayAmbiencePath = AssetPaths.ambienceForest;
  final Map<String, int> _sfxCycleIndices = {};
  bool _isAppForeground = true;
  bool _pausedByLifecycle = false;

  AudioService._();

  /// Replaces the audio backend (used in tests).
  @visibleForTesting
  void setBackendForTesting(AudioBackend backend) {
    _completeSub?.cancel();
    _backend = backend;
    _completeSub = backend.onBgmComplete.listen((_) => _handleBgmComplete());
  }

  /// Resets settings to defaults (used in tests).
  @visibleForTesting
  void resetForTesting() {
    _mode = AudioContextMode.none;
    _sfxEnabled = true;
    _sfxVolume = 1.0;
    _bgmEnabled = true;
    _bgmVolume = 0.65;
    _gameplayAmbienceEnabled = true;
    _gameplayAmbienceVolume = 0.70;
    _enabledTrackIds
      ..clear()
      ..addAll(['new_sunrise', 'town_theme', 'tad_unexplored']);
    _currentLobbyTrackId = 'new_sunrise';
    _currentGameplayAmbiencePath = AssetPaths.ambienceForest;
    _sfxCycleIndices.clear();
    _isAppForeground = true;
    _pausedByLifecycle = false;
    notifyListeners();
  }

  AudioBackend _ensureBackend() {
    if (_backend != null) return _backend!;
    final isTestBinding =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    final created =
        isTestBinding ? _NoopAudioBackend() : _AudioplayersBackend();
    _backend = created;
    _completeSub = created.onBgmComplete.listen((_) => _handleBgmComplete());
    return created;
  }

  AudioContextMode get mode => _mode;
  bool get sfxEnabled => _sfxEnabled;
  double get sfxVolume => _sfxVolume;
  bool get bgmEnabled => _bgmEnabled;
  double get bgmVolume => _bgmVolume;
  bool get gameplayAmbienceEnabled => _gameplayAmbienceEnabled;
  double get gameplayAmbienceVolume => _gameplayAmbienceVolume;
  String get currentLobbyTrackId => _currentLobbyTrackId;

  List<BgmTrack> get enabledLobbyTracks =>
      lobbyTracks.where((t) => _enabledTrackIds.contains(t.id)).toList();

  bool isTrackEnabled(String trackId) => _enabledTrackIds.contains(trackId);

  BgmTrack? get currentLobbyTrack {
    for (final track in lobbyTracks) {
      if (track.id == _currentLobbyTrackId) return track;
    }
    return null;
  }

  Future<void> playClick() => playSfx(AssetPaths.sfxClick);
  Future<void> playToggleLeft() => playSfx(AssetPaths.sfxClick);
  Future<void> playToggleRight() => playSfx(AssetPaths.sfxClick);
  Future<void> playSelect() => playSfx(AssetPaths.sfxClick);
  Future<void> playError() => playSfx(AssetPaths.sfxError);
  Future<void> playUpgrade() => playSfx(AssetPaths.sfxUpgrade);
  Future<void> playVictory() => playSfx(AssetPaths.sfxVictory);
  Future<void> playGameOver() => playSfx(AssetPaths.sfxGameOver);
  Future<void> playPlusHp() => playSfx(AssetPaths.sfxPlusHp);
  Future<void> playWind() => playSfx(AssetPaths.sfxWind);
  Future<void> playMonsterAttack() => playSfx(AssetPaths.sfxMonsterAttack);

  Future<void> playHeroAttack() =>
      _playNextInCycle('hero_attack', AssetPaths.sfxHeroAttackCycle);

  Future<void> playHeroDamageReaction({bool isBoss = false}) => _playNextInCycle(
        isBoss ? 'boss_hit_react' : 'hero_hit_react',
        isBoss
            ? [
                AssetPaths.sfxPigGrunt,
                AssetPaths.sfxHeroHit,
                ...AssetPaths.sfxGruntCycle,
              ]
            : [AssetPaths.sfxHeroHit, ...AssetPaths.sfxGruntCycle],
      );

  Future<void> playMonsterEncounter({required bool isBoss}) {
    if (isBoss) {
      return playSfx(AssetPaths.sfxPigGrunt);
    }
    return _playNextInCycle('mini_monster', AssetPaths.sfxMiniMonsterCycle);
  }

  Future<void> playMonsterHit() =>
      _playNextInCycle('monster_hit', AssetPaths.sfxMonsterHitCycle);

  Future<void> playMonsterDefeated() =>
      _playNextInCycle('monster_defeated', AssetPaths.sfxMonsterDefeatedCycle);

  Future<void> playHeroStep(String heroId) {
    switch (heroId) {
      case 'aldric':
        return _playNextInCycle('step_metal', AssetPaths.sfxStepMetalCycle);
      case 'raven':
        return _playNextInCycle('step_leather', AssetPaths.sfxStepLeatherCycle);
      default:
        return _playNextInCycle('step_cloth', AssetPaths.sfxStepClothCycle);
    }
  }

  Future<void> _playNextInCycle(String cycleKey, List<String> paths) async {
    if (paths.isEmpty) return;
    final idx = (_sfxCycleIndices[cycleKey] ?? 0) % paths.length;
    _sfxCycleIndices[cycleKey] = (idx + 1) % paths.length;
    await playSfx(paths[idx]);
  }

  Future<void> playSfx(String assetPath) async {
    if (!_isAppForeground || !_sfxEnabled || _sfxVolume <= 0) return;
    await _ensureBackend().playSfx(assetPath, volume: _sfxVolume);
  }

  /// Warms short UI SFX in memory so clicks and alerts play without lag.
  Future<void> preloadLobbySfx() async {
    await _ensureBackend().preloadSfx(const [
      AssetPaths.sfxClick,
      AssetPaths.sfxError,
    ]);
  }

  /// Warms combat and hero-specific footstep SFX so battle sounds have zero delay.
  Future<void> preloadGameplaySfx({required String heroId}) async {
    final stepPaths = switch (heroId) {
      'aldric' => AssetPaths.sfxStepMetalCycle,
      'raven' => AssetPaths.sfxStepLeatherCycle,
      _ => AssetPaths.sfxStepClothCycle,
    };
    await _ensureBackend().preloadSfx([
      AssetPaths.sfxClick,
      AssetPaths.sfxError,
      AssetPaths.sfxWind,
      AssetPaths.sfxHeroHit,
      AssetPaths.sfxMonsterAttack,
      AssetPaths.sfxPigGrunt,
      ...AssetPaths.sfxHeroAttackCycle,
      ...AssetPaths.sfxGruntCycle,
      ...AssetPaths.sfxMiniMonsterCycle,
      ...AssetPaths.sfxMonsterHitCycle,
      ...AssetPaths.sfxMonsterDefeatedCycle,
      ...stepPaths,
    ]);
  }

  /// Stops or pauses background music when the app leaves the foreground (e.g.
  /// Home button, Recent Apps switcher, or locked screen) and resumes when open.
  Future<void> handleAppLifecycleState(AppLifecycleState state) async {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_isAppForeground) return;
        _isAppForeground = true;
        if (!_pausedByLifecycle) return;
        _pausedByLifecycle = false;

        final shouldPlayLobby = _mode == AudioContextMode.lobby &&
            _bgmEnabled &&
            _bgmVolume > 0 &&
            enabledLobbyTracks.isNotEmpty;
        final shouldPlayGameplay = _mode == AudioContextMode.gameplay &&
            _gameplayAmbienceEnabled &&
            _gameplayAmbienceVolume > 0;
        if (shouldPlayLobby || shouldPlayGameplay) {
          final resumed = await _ensureBackend().resumeBgm();
          if (!resumed) {
            await _syncCurrentMusic();
          }
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _isAppForeground = false;
        if (_mode != AudioContextMode.none) {
          _pausedByLifecycle = true;
          await _ensureBackend().pauseBgm();
        }
      case AppLifecycleState.detached:
        _isAppForeground = false;
        _pausedByLifecycle = false;
        await _ensureBackend().stopBgm();
    }
  }

  Future<void> startLobbyMusic() async {
    _mode = AudioContextMode.lobby;
    _pausedByLifecycle = false;
    unawaited(preloadLobbySfx());
    await _syncCurrentMusic();
  }

  Future<void> startGameplayAmbience({String? mapAmbiencePath}) async {
    if (mapAmbiencePath != null && mapAmbiencePath.isNotEmpty) {
      _currentGameplayAmbiencePath = mapAmbiencePath;
    }
    _mode = AudioContextMode.gameplay;
    _pausedByLifecycle = false;
    await _syncCurrentMusic();
  }

  Future<void> resumeLobbyMusic() async {
    _mode = AudioContextMode.lobby;
    _pausedByLifecycle = false;
    await _syncCurrentMusic();
  }

  Future<void> setSfxEnabled(bool enabled) async {
    if (_sfxEnabled == enabled) return;
    _sfxEnabled = enabled;
    notifyListeners();
  }

  Future<void> setSfxVolume(double volume) async {
    _sfxVolume = volume.clamp(0.0, 1.0);
    notifyListeners();
  }

  Future<void> setBgmEnabled(bool enabled) async {
    if (_bgmEnabled == enabled) return;
    _bgmEnabled = enabled;
    notifyListeners();
    if (_mode == AudioContextMode.lobby) {
      await _syncCurrentMusic();
    }
  }

  Future<void> setBgmVolume(double volume) async {
    _bgmVolume = volume.clamp(0.0, 1.0);
    notifyListeners();
    if (_mode == AudioContextMode.lobby) {
      await _ensureBackend().setBgmVolume(_bgmVolume);
    }
  }

  Future<void> setGameplayAmbienceEnabled(bool enabled) async {
    if (_gameplayAmbienceEnabled == enabled) return;
    _gameplayAmbienceEnabled = enabled;
    notifyListeners();
    if (_mode == AudioContextMode.gameplay) {
      await _syncCurrentMusic();
    }
  }

  Future<void> setGameplayAmbienceVolume(double volume) async {
    _gameplayAmbienceVolume = volume.clamp(0.0, 1.0);
    notifyListeners();
    if (_mode == AudioContextMode.gameplay) {
      await _ensureBackend().setBgmVolume(_gameplayAmbienceVolume);
    }
  }

  Future<void> setTrackEnabled(String trackId, bool enabled) async {
    if (enabled) {
      _enabledTrackIds.add(trackId);
    } else {
      _enabledTrackIds.remove(trackId);
    }

    final activeTracks = enabledLobbyTracks;
    if (activeTracks.isNotEmpty &&
        !_enabledTrackIds.contains(_currentLobbyTrackId)) {
      _currentLobbyTrackId = activeTracks.first.id;
    }

    notifyListeners();
    if (_mode == AudioContextMode.lobby) {
      await _syncCurrentMusic();
    }
  }

  Future<void> selectLobbyTrack(String trackId) async {
    _enabledTrackIds.add(trackId);
    _currentLobbyTrackId = trackId;
    notifyListeners();
    if (_mode == AudioContextMode.lobby || _mode == AudioContextMode.none) {
      _mode = AudioContextMode.lobby;
      await _syncCurrentMusic();
    }
  }

  Future<void> _syncCurrentMusic() async {
    if (!_isAppForeground) return;
    final backend = _ensureBackend();
    if (_mode == AudioContextMode.gameplay) {
      if (!_gameplayAmbienceEnabled || _gameplayAmbienceVolume <= 0) {
        await backend.stopBgm();
        return;
      }
      await backend.playBgm(
        _currentGameplayAmbiencePath,
        volume: _gameplayAmbienceVolume,
        loop: true,
      );
      return;
    }

    if (_mode == AudioContextMode.lobby) {
      final activeTracks = enabledLobbyTracks;
      if (!_bgmEnabled || _bgmVolume <= 0 || activeTracks.isEmpty) {
        await backend.stopBgm();
        return;
      }

      if (!activeTracks.any((t) => t.id == _currentLobbyTrackId)) {
        _currentLobbyTrackId = activeTracks.first.id;
      }

      final track = currentLobbyTrack ?? activeTracks.first;
      await backend.playBgm(
        track.assetPath,
        volume: _bgmVolume,
        loop: activeTracks.length == 1,
      );
    }
  }

  Future<void> _handleBgmComplete() async {
    if (_mode != AudioContextMode.lobby) return;
    final activeTracks = enabledLobbyTracks;
    if (!_bgmEnabled || activeTracks.isEmpty) return;

    final currentIdx = activeTracks.indexWhere(
      (t) => t.id == _currentLobbyTrackId,
    );
    final nextIdx = currentIdx < 0 ? 0 : (currentIdx + 1) % activeTracks.length;
    _currentLobbyTrackId = activeTracks[nextIdx].id;
    notifyListeners();
    await _syncCurrentMusic();
  }
}
