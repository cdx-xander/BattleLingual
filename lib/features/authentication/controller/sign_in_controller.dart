import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:flutter/foundation.dart';

/// Holds state for Terms acceptance, Google Sign-In, and 2-device conflict takeover.
class SignInController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;

  bool _termsAccepted = false;
  bool _isLoading = false;
  String? _errorMessage;

  bool get termsAccepted => _termsAccepted;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setTermsAccepted(bool value) {
    _termsAccepted = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  Future<SignInOutcome?> attemptGoogleSignIn() async {
    if (_isLoading) return null;
    if (!_termsAccepted) {
      _errorMessage =
          'Please accept the Terms & Privacy Policy before signing in.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final outcome = await _state.signInWithGoogle(
      termsAccepted: _termsAccepted,
    );

    _isLoading = false;
    if (!outcome.success && outcome.conflict == null) {
      _errorMessage = outcome.errorMessage ?? 'Unable to sign in.';
    }
    notifyListeners();
    return outcome;
  }

  Future<SignInOutcome> resolveDeviceTakeOver() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resolved = await _state.resolvePendingSignInTakeOver();
    _isLoading = false;
    if (!resolved.success) {
      _errorMessage = resolved.errorMessage ?? 'Unable to switch devices.';
    }
    notifyListeners();
    return resolved;
  }

  void cancelDeviceConflict() {
    _state.clearPendingSignInConflict();
    notifyListeners();
  }
}
