import 'dart:async';

import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:flutter/foundation.dart';

/// Manages splash progress messaging and decides the next route after boot.
class SplashController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;
  bool _disposed = false;

  double _loadingProgress = 0.0;
  String _loadingStatus = 'Preparing BattleLingual...';

  static const List<String> _messages = [
    'Loading game resources...',
    'Checking saved progress on your phone...',
    'Preparing Spanish lessons & audio...',
    'Preparing battle arenas...',
    'Ready to play!',
  ];

  double get loadingProgress => _loadingProgress;
  String get loadingStatus => _loadingStatus;

  Future<String?> runStartupSequence() async {
    final initFuture = _state.initialize();
    for (int i = 0; i < _messages.length; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (_disposed) return null;
      _loadingProgress = (i + 1) / _messages.length;
      _loadingStatus = _messages[i];
      notifyListeners();
    }

    await initFuture;
    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (_disposed) return null;

    return _state.isSignedIn ? AppRoutes.lobby : AppRoutes.signIn;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
