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
  Future<void> stopBgm();
  Future<void> playSfx(String assetPath, {required double volume});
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

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final List<AudioPlayer> _sfxPlayers = List.generate(3, (_) => AudioPlayer());
  int _sfxCursor = 0;
  bool _bgmContextApplied = false;
  final List<bool> _sfxContextApplied = [false, false, false];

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
  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  @override
  Future<void> playSfx(String assetPath, {required double volume}) async {
    try {
      final slot = _sfxCursor;
      _sfxCursor = (_sfxCursor + 1) % _sfxPlayers.length;
      final player = _sfxPlayers[slot];
      if (!_sfxContextApplied[slot]) {
        await player.setAudioContext(_sfxAudioContext);
        _sfxContextApplied[slot] = true;
      }
      await player.stop();
      await player.setReleaseMode(ReleaseMode.release);
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.play(
        AssetSource(_stripAssetsPrefix(assetPath)),
        ctx: _sfxAudioContext,
      );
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
  Future<void> stopBgm() async {}

  @override
  Future<void> playSfx(String assetPath, {required double volume}) async {}
}

/// Manages game SFX (`toggle_001`, `toggle_002`, `select_007`),
/// the customizable looping Lobby BGM playlist, and gameplay Forest Ambience.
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

  Future<void> playToggleLeft() => playSfx(AssetPaths.sfxToggleLeft);
  Future<void> playToggleRight() => playSfx(AssetPaths.sfxToggleRight);
  Future<void> playSelect() => playSfx(AssetPaths.sfxSelect);

  Future<void> playSfx(String assetPath) async {
    if (!_sfxEnabled || _sfxVolume <= 0) return;
    await _ensureBackend().playSfx(assetPath, volume: _sfxVolume);
  }

  Future<void> startLobbyMusic() async {
    _mode = AudioContextMode.lobby;
    await _syncCurrentMusic();
  }

  Future<void> startGameplayAmbience() async {
    _mode = AudioContextMode.gameplay;
    await _syncCurrentMusic();
  }

  Future<void> resumeLobbyMusic() async {
    _mode = AudioContextMode.lobby;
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
    final backend = _ensureBackend();
    if (_mode == AudioContextMode.gameplay) {
      if (!_gameplayAmbienceEnabled || _gameplayAmbienceVolume <= 0) {
        await backend.stopBgm();
        return;
      }
      await backend.playBgm(
        AssetPaths.musicForestAmbience,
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
