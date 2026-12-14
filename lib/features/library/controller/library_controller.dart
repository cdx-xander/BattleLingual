import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/services/library_tts_service.dart';
import 'package:flutter/material.dart';

/// Coordinates Library category selection, search filtering, mastery toggles, and TTS playback.
class LibraryController extends ChangeNotifier {
  final GameStateService _state = GameStateService.instance;
  final LibraryTtsService ttsService = LibraryTtsService();
  final TextEditingController searchController = TextEditingController();

  late List<LibraryWordItem> _words;
  late String _selectedTopicId;
  late String _selectedWordId;
  String _searchQuery = '';
  bool _isSlowSpeech = false;
  String? _speakingKey;
  bool _disposed = false;

  VoidCallback? onTtsErrorCallback;
  ValueChanged<String>? onSpeechError;

  LibraryController({
    LibraryCategory? initialCategory,
    String? initialTopicId,
  }) {
    final trimmedTopicId = initialTopicId?.trim() ?? '';
    _selectedTopicId = trimmedTopicId.isNotEmpty
        ? trimmedTopicId
        : (initialCategory ?? LibraryCategory.greetings).name;
    _words = List<LibraryWordItem>.from(_state.libraryWords);
    _selectedWordId = _words.isEmpty
        ? ''
        : _words
            .firstWhere(
              (item) => item.effectiveTopicId == _selectedTopicId,
              orElse: () => _words.first,
            )
            .id;

    _state.addListener(_onGameStateChanged);
    ttsService.onComplete = () {
      if (_disposed) return;
      _speakingKey = null;
      notifyListeners();
    };
    ttsService.onError = (message) {
      if (_disposed) return;
      _speakingKey = null;
      notifyListeners();
      onSpeechError?.call(message);
    };
  }

  List<LibraryTopic> get topics => _state.availableTopics;
  String get selectedTopicId => _selectedTopicId;
  LibraryTopic get selectedTopic => _state.topicById(_selectedTopicId);
  LibraryCategory get selectedCategory =>
      tryParseLibraryCategory(_selectedTopicId) ?? LibraryCategory.greetings;
  bool get isSlowSpeech => _isSlowSpeech;
  String? get speakingKey => _speakingKey;
  int get totalWordCount => _words.length;
  int get masteredCount => _words.where((w) => w.isMastered).length;

  Map<String, int> get topicCounts {
    final counts = <String, int>{
      for (final topic in topics) topic.id: 0,
    };
    for (final word in _words) {
      final tid = word.effectiveTopicId;
      counts[tid] = (counts[tid] ?? 0) + 1;
    }
    return counts;
  }

  Map<LibraryCategory, int> get categoryCounts {
    final counts = <LibraryCategory, int>{
      for (final category in LibraryCategory.values) category: 0,
    };
    for (final word in _words) {
      final cat = tryParseLibraryCategory(word.effectiveTopicId);
      if (cat != null) {
        counts[cat] = (counts[cat] ?? 0) + 1;
      }
    }
    return counts;
  }

  List<LibraryWordItem> get visibleWords {
    final query = _searchQuery.trim().toLowerCase();
    return _words.where((word) {
      if (word.effectiveTopicId != _selectedTopicId) return false;
      if (query.isEmpty) return true;
      return word.spanish.toLowerCase().contains(query) ||
          word.english.toLowerCase().contains(query) ||
          word.phonetic.toLowerCase().contains(query);
    }).toList();
  }

  LibraryWordItem get selectedWord {
    if (_words.isEmpty) {
      return defaultSpanishLibraryWords.first;
    }
    return _words.firstWhere(
      (word) => word.id == _selectedWordId,
      orElse: () {
        final visible = visibleWords;
        return visible.isNotEmpty ? visible.first : _words.first;
      },
    );
  }

  void _onGameStateChanged() {
    if (_disposed) return;
    _words = List<LibraryWordItem>.from(_state.libraryWords);
    final availableTopicIds = topics.map((t) => t.id).toSet();
    if (!availableTopicIds.contains(_selectedTopicId) && topics.isNotEmpty) {
      _selectedTopicId = topics.first.id;
    }
    final visible = visibleWords;
    if (visible.isNotEmpty && !visible.any((w) => w.id == _selectedWordId)) {
      _selectedWordId = visible.first.id;
    }
    notifyListeners();
  }

  void selectCategory(LibraryCategory category) => selectTopic(category.name);

  void selectTopic(String topicId) {
    _selectedTopicId = topicId;
    searchController.clear();
    _searchQuery = '';
    final visible = visibleWords;
    if (visible.isNotEmpty) {
      _selectedWordId = visible.first.id;
    }
    notifyListeners();
  }

  void updateSearch(String value) {
    _searchQuery = value;
    final filtered = visibleWords;
    if (filtered.isNotEmpty && !filtered.any((w) => w.id == _selectedWordId)) {
      _selectedWordId = filtered.first.id;
    }
    notifyListeners();
  }

  void clearSearch() {
    searchController.clear();
    _searchQuery = '';
    notifyListeners();
  }

  void selectWord(String wordId) {
    _selectedWordId = wordId;
    notifyListeners();
  }

  void stepSelection(int delta) {
    final visible = visibleWords;
    final index = visible.indexWhere((w) => w.id == _selectedWordId);
    if (index == -1) return;
    final nextIndex = index + delta;
    if (nextIndex < 0 || nextIndex >= visible.length) return;
    _selectedWordId = visible[nextIndex].id;
    notifyListeners();
  }

  void toggleSpeechSpeed() {
    _isSlowSpeech = !_isSlowSpeech;
    notifyListeners();
  }

  void speak(String text, String key) {
    _speakingKey = key;
    notifyListeners();
    ttsService.speak(text, slow: _isSlowSpeech);
  }

  Future<void> toggleMastered(LibraryWordItem target) async {
    final nextValue = !target.isMastered;
    _words = _words
        .map(
          (item) => item.id == target.id
              ? item.copyWith(isMastered: nextValue)
              : item,
        )
        .toList();
    notifyListeners();
    await _state.setWordMastered(target.id, nextValue);
  }

  @override
  void dispose() {
    _disposed = true;
    _state.removeListener(_onGameStateChanged);
    ttsService.onComplete = null;
    ttsService.onError = null;
    searchController.dispose();
    ttsService.dispose();
    super.dispose();
  }
}
