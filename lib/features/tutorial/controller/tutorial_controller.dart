import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:flutter/foundation.dart';

/// Sequential steps of the real-screen interactive tour ("tap this -> tap that -> play").
enum TutorialTourStep {
  lobbyProfile,
  lobbyLibrary,
  libraryListen,
  libraryBack,
  lobbyPlay,
  topicSelect,
  gameplayMiniMap,
  gameplayMove,
  gameplayQuiz,
}

/// Global controller driving the multi-screen spotlight coach-mark tour across
/// Lobby -> Library -> Topic Selection -> live Gameplay.
class TutorialController extends ChangeNotifier {
  static final TutorialController instance = TutorialController._();

  TutorialController._();

  TutorialTourStep? _currentStep;
  bool _markCompletedOnClose = false;
  bool _disposed = false;

  TutorialTourStep? get currentStep => _currentStep;
  bool get isActive => _currentStep != null;
  bool get markCompletedOnClose => _markCompletedOnClose;

  int get stepNumber => _currentStep == null ? 0 : _currentStep!.index + 1;
  int get totalSteps => TutorialTourStep.values.length;

  /// Starts the full guided exploration tour beginning in the Lobby.
  void startLobbyTour({bool markCompletedOnClose = true}) {
    _markCompletedOnClose = markCompletedOnClose;
    _currentStep = TutorialTourStep.lobbyProfile;
    _safeNotify();
  }

  /// Starts only the in-battle interactive tour (e.g. from In-Game Settings -> How to Play).
  void startGameplayTour({bool markCompletedOnClose = false}) {
    _markCompletedOnClose = markCompletedOnClose;
    _currentStep = TutorialTourStep.gameplayMiniMap;
    _safeNotify();
  }

  /// Moves to a specific [step] unconditionally while a tour is active.
  void goToStep(TutorialTourStep step) {
    if (!isActive || _currentStep == step) return;
    _currentStep = step;
    _safeNotify();
  }

  /// Advances from [expected] to [next] only if the tour is currently on [expected].
  void advanceFromStep(
    TutorialTourStep expected, {
    required TutorialTourStep next,
  }) {
    if (_currentStep != expected) return;
    _currentStep = next;
    _safeNotify();
  }

  /// Handles exiting a sub-screen cleanly while a tour step is active on it.
  void handleScreenExited({
    required Set<TutorialTourStep> screenSteps,
    TutorialTourStep? fallbackStep,
  }) {
    if (_currentStep == null || !screenSteps.contains(_currentStep)) return;
    if (fallbackStep != null) {
      _currentStep = fallbackStep;
      _safeNotify();
    } else {
      skipOrFinishTour();
    }
  }

  /// Ends the tour only if currently sitting on [expectedStep].
  Future<void> completeIfAtStep(TutorialTourStep expectedStep) async {
    if (_currentStep != expectedStep) return;
    await skipOrFinishTour();
  }

  /// Exits the tour cleanly and persists completion when triggered from first-time onboarding.
  Future<void> skipOrFinishTour() async {
    final shouldPersist = _markCompletedOnClose;
    _currentStep = null;
    _markCompletedOnClose = false;
    _safeNotify();
    if (shouldPersist) {
      await GameStateService.instance.markTutorialCompleted();
    }
  }

  void resetForTesting() {
    _currentStep = null;
    _markCompletedOnClose = false;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
