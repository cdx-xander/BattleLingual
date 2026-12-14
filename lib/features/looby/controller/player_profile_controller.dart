import 'dart:convert';

import 'package:battlelingual/core/models/player_data_models.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// State manager for the 4 tabs inside the Player Profile & Cloud Backup modal.
class PlayerProfileController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController usernameController;
  final TextEditingController logSearchController = TextEditingController();
  final TextEditingController reportSearchController = TextEditingController();
  final TextEditingController securityDescController = TextEditingController();

  int _selectedTab = 0;
  String _logFilter = 'all';
  bool? _reportOutcomeFilter;
  String _securityCategory = 'Unauthorized Login';
  String? _bannerMessage;
  bool _bannerIsError = false;
  bool _syncBusy = false;

  PlayerProfileController() {
    usernameController = TextEditingController(text: _state.username);
    _state.addListener(_onStateChanged);
  }

  GameStateService get gameState => _state;
  int get selectedTab => _selectedTab;
  String get logFilter => _logFilter;
  bool? get reportOutcomeFilter => _reportOutcomeFilter;
  String get securityCategory => _securityCategory;
  String? get bannerMessage => _bannerMessage;
  bool get bannerIsError => _bannerIsError;
  bool get syncBusy => _syncBusy;

  void _onStateChanged() => notifyListeners();

  void setBanner(String message, {bool isError = false}) {
    _bannerMessage = message;
    _bannerIsError = isError;
    notifyListeners();
  }

  void selectTab(int index) {
    _selectedTab = index;
    if (index == 3 && _state.unreadNotificationCount > 0) {
      _state.markAllLogsRead();
    }
    notifyListeners();
  }

  void setLogFilter(String value) {
    _logFilter = value;
    notifyListeners();
  }

  void setReportOutcomeFilter(bool? value) {
    _reportOutcomeFilter = value;
    notifyListeners();
  }

  void setSecurityCategory(String value) {
    _securityCategory = value;
    notifyListeners();
  }

  void refreshFilters() => notifyListeners();

  List<ActivityLogRecord> get filteredLogs {
    final query = logSearchController.text.trim().toLowerCase();
    return _state.activityLogs.where((log) {
      if (_logFilter != 'all' && log.eventType != _logFilter) return false;
      if (query.isNotEmpty) {
        final hay = '${log.title} ${log.details}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  List<BattleReportRecord> get filteredReports {
    final query = reportSearchController.text.trim().toLowerCase();
    return _state.battleReports.where((r) {
      if (_reportOutcomeFilter != null && r.isVictory != _reportOutcomeFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay = '${r.mapName} ${r.topicLabel} ${r.heroId}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> saveUsername() async {
    final err = await _state.updateProfile(username: usernameController.text);
    if (err != null) {
      setBanner(err, isError: true);
    } else {
      setBanner('Adventurer name updated to ${_state.username}.');
    }
  }

  Future<void> pickAvatar(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 78,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > 350 * 1024) {
        setBanner('Please choose a photo smaller than 350 KB.', isError: true);
        return;
      }
      final err = await _state.updateProfile(
        avatarPath: picked.path,
        avatarBase64: base64Encode(bytes),
      );
      if (err != null) {
        setBanner(err, isError: true);
      } else {
        setBanner('Profile photo updated successfully.');
      }
    } catch (_) {
      setBanner(
        source == ImageSource.camera
            ? 'Camera is unavailable on this device.'
            : 'Unable to open picture browser on this device.',
        isError: true,
      );
    }
  }

  Future<void> removeAvatar() async {
    final err = await _state.updateProfile(clearAvatar: true);
    if (err != null) {
      setBanner(err, isError: true);
    } else {
      setBanner('Profile photo cleared.');
    }
  }

  Future<void> toggleAutoSync(bool value) async {
    await _state.updateProfile(autoSyncEnabled: value);
    setBanner(
      value
          ? 'Auto-sync enabled: progress backs up automatically online.'
          : 'Auto-sync paused. You can back up manually anytime.',
    );
  }

  Future<void> runBackup() async {
    _syncBusy = true;
    notifyListeners();
    final res = await _state.backupNow();
    _syncBusy = false;
    setBanner(res.message, isError: !res.success);
  }

  Future<void> runRestore() async {
    _syncBusy = true;
    notifyListeners();
    final res = await _state.restoreNow();
    if (res.success) {
      usernameController.text = _state.username;
    }
    _syncBusy = false;
    setBanner(res.message, isError: !res.success);
  }

  Future<void> submitSecurityReport() async {
    final res = await _state.submitSecurityReport(
      category: _securityCategory,
      description: securityDescController.text,
    );
    if (res.success) {
      securityDescController.clear();
    }
    setBanner(res.message, isError: !res.success);
  }

  Future<void> deleteReport(int id) => _state.deleteBattleReport(id);
  Future<void> clearAllReports() => _state.clearBattleReports();
  Future<void> signOut() => _state.signOut();

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    usernameController.dispose();
    logSearchController.dispose();
    reportSearchController.dispose();
    securityDescController.dispose();
    super.dispose();
  }
}
