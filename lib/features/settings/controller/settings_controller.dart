import 'package:battlelingual/core/services/audio_service.dart';
import 'package:flutter/foundation.dart';

/// Connects the Settings modal to [AudioService] cleanly.
class SettingsController extends ChangeNotifier {
  final AudioService _audio = AudioService.instance;

  SettingsController() {
    _audio.addListener(_onAudioChanged);
  }

  AudioService get audio => _audio;

  void _onAudioChanged() => notifyListeners();

  void toggleSfx(bool value) {
    _audio.setSfxEnabled(value);
    if (value) _audio.playSelect();
  }

  void setSfxVolume(double value) => _audio.setSfxVolume(value);

  void toggleLobbyBgm(bool value) {
    _audio.playSelect();
    _audio.setBgmEnabled(value);
  }

  void setLobbyBgmVolume(double value) => _audio.setBgmVolume(value);

  void toggleGameplayAmbience(bool value) {
    _audio.playSelect();
    _audio.setGameplayAmbienceEnabled(value);
  }

  void setGameplayAmbienceVolume(double value) =>
      _audio.setGameplayAmbienceVolume(value);

  void toggleTrack(String id, bool enabled) {
    _audio.playSelect();
    _audio.setTrackEnabled(id, enabled);
  }

  void playTrack(String id) {
    _audio.playSelect();
    _audio.selectLobbyTrack(id);
  }

  @override
  void dispose() {
    _audio.removeListener(_onAudioChanged);
    super.dispose();
  }
}
