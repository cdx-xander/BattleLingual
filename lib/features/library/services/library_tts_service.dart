import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Wraps [FlutterTts] to provide Spanish pronunciation playback for Library items.
class LibraryTtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _initialized = false;
  bool _stoppingForNewSpeech = false;

  VoidCallback? onStart;
  VoidCallback? onComplete;
  ValueChanged<String>? onError;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    try {
      await _flutterTts.awaitSpeakCompletion(true);
      final isSpanishSupported = await _flutterTts.isLanguageAvailable('es-ES');
      if (isSpanishSupported == true) {
        await _flutterTts.setLanguage('es-ES');
      } else {
        final isGenericSpanish = await _flutterTts.isLanguageAvailable('es');
        if (isGenericSpanish == true) {
          await _flutterTts.setLanguage('es');
        }
      }
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setStartHandler(() {
        onStart?.call();
      });
      _flutterTts.setCompletionHandler(() {
        if (_stoppingForNewSpeech) return;
        onComplete?.call();
      });
      _flutterTts.setCancelHandler(() {
        if (_stoppingForNewSpeech) return;
        onComplete?.call();
      });
      _flutterTts.setErrorHandler((message) {
        onError?.call(message.toString());
        if (!_stoppingForNewSpeech) onComplete?.call();
      });
      _initialized = true;
    } on MissingPluginException {
      // Ignore missing platform TTS plugin in headless tests.
    } catch (error) {
      onError?.call(error.toString());
    }
  }

  /// Speaks the provided Spanish [text] aloud at normal or slow learning speed.
  Future<void> speak(String text, {bool slow = false}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    try {
      await _ensureInitialized();
      _stoppingForNewSpeech = true;
      await _flutterTts.stop();
      _stoppingForNewSpeech = false;
      await _flutterTts.setSpeechRate(slow ? 0.32 : 0.48);
      onStart?.call();
      await _flutterTts.speak(trimmed);
    } on MissingPluginException {
      _stoppingForNewSpeech = false;
      onComplete?.call();
    } catch (error) {
      _stoppingForNewSpeech = false;
      onError?.call(error.toString());
      onComplete?.call();
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (_) {
      // Ignore stop errors on unsupported platforms or tests.
    }
  }

  void dispose() {
    stop();
  }
}
