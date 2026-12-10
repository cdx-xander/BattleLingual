import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/services/library_tts_service.dart';
import 'package:battlelingual/features/library/widgets/library_background.dart';
import 'package:battlelingual/features/library/widgets/library_category_sidebar.dart';
import 'package:battlelingual/features/library/widgets/library_header.dart';
import 'package:battlelingual/features/library/widgets/library_word_detail_panel.dart';
import 'package:battlelingual/features/library/widgets/library_word_list.dart';
import 'package:flutter/material.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.initialCategory});

  final LibraryCategory? initialCategory;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final LibraryTtsService _ttsService = LibraryTtsService();
  final TextEditingController _searchController = TextEditingController();

  late List<LibraryWordItem> _words;
  late LibraryCategory _selectedCategory;
  late String _selectedWordId;
  String _searchQuery = '';
  bool _isSlowSpeech = false;
  String? _speakingKey;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? LibraryCategory.greetings;
    _words = List<LibraryWordItem>.from(GameStateService.instance.libraryWords);
    _selectedWordId = _words
        .firstWhere(
          (item) => item.category == _selectedCategory,
          orElse: () => _words.first,
        )
        .id;
    GameStateService.instance.addListener(_onStateChanged);

    _ttsService.onComplete = () {
      if (!mounted) return;
      setState(() => _speakingKey = null);
    };
    _ttsService.onError = (message) {
      if (!mounted) return;
      setState(() => _speakingKey = null);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Speech unavailable: $message'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 2),
          ),
        );
    };
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {
      _words = List<LibraryWordItem>.from(GameStateService.instance.libraryWords);
    });
  }

  @override
  void dispose() {
    GameStateService.instance.removeListener(_onStateChanged);
    _searchController.dispose();
    _ttsService.dispose();
    super.dispose();
  }

  Map<LibraryCategory, int> get _categoryCounts {
    final counts = <LibraryCategory, int>{
      for (final category in LibraryCategory.values) category: 0,
    };
    for (final word in _words) {
      counts[word.category] = (counts[word.category] ?? 0) + 1;
    }
    return counts;
  }

  List<LibraryWordItem> get _visibleWords {
    final query = _searchQuery.trim().toLowerCase();
    return _words.where((word) {
      if (word.category != _selectedCategory) return false;
      if (query.isEmpty) return true;
      return word.spanish.toLowerCase().contains(query) ||
          word.english.toLowerCase().contains(query) ||
          word.phonetic.toLowerCase().contains(query);
    }).toList();
  }

  LibraryWordItem get _selectedWord {
    return _words.firstWhere(
      (word) => word.id == _selectedWordId,
      orElse: () => _words.first,
    );
  }

  int get _masteredCount => _words.where((word) => word.isMastered).length;

  void _selectCategory(LibraryCategory category) {
    setState(() {
      _selectedCategory = category;
      _searchController.clear();
      _searchQuery = '';
      final visible = _visibleWords;
      if (visible.isNotEmpty) {
        _selectedWordId = visible.first.id;
      }
    });
  }

  void _speak(String text, String key) {
    setState(() => _speakingKey = key);
    _ttsService.speak(text, slow: _isSlowSpeech);
  }

  void _toggleMastered(LibraryWordItem target) {
    setState(() {
      _words = _words
          .map(
            (item) => item.id == target.id
                ? item.copyWith(isMastered: !item.isMastered)
                : item,
          )
          .toList();
    });
  }

  void _stepSelection(int delta, List<LibraryWordItem> visibleWords) {
    final index = visibleWords.indexWhere((w) => w.id == _selectedWordId);
    if (index == -1) return;
    final nextIndex = index + delta;
    if (nextIndex < 0 || nextIndex >= visibleWords.length) return;
    setState(() => _selectedWordId = visibleWords[nextIndex].id);
  }

  @override
  Widget build(BuildContext context) {
    final visibleWords = _visibleWords;
    final activeWord = _selectedWord;
    final activeIndex =
        visibleWords.indexWhere((word) => word.id == activeWord.id);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // BACKGROUND
          const LibraryBackground(),

          // TOP HEADER
          Positioned(
            top: ResponsiveUtils.height(context, 10),
            left: ResponsiveUtils.width(context, 18),
            right: ResponsiveUtils.width(context, 18),
            height: ResponsiveUtils.height(context, 48),
            child: LibraryHeader(
              masteredCount: _masteredCount,
              totalCount: _words.length,
              isSlowSpeech: _isSlowSpeech,
              onToggleSpeechSpeed: () {
                setState(() => _isSlowSpeech = !_isSlowSpeech);
              },
            ),
          ),

          // MAIN 3-COLUMN MASTER-DETAIL LAYOUT
          Positioned(
            top: ResponsiveUtils.height(context, 66),
            bottom: ResponsiveUtils.height(context, 12),
            left: ResponsiveUtils.width(context, 18),
            right: ResponsiveUtils.width(context, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // LEFT: SPANISH CATEGORIES
                SizedBox(
                  width: ResponsiveUtils.width(context, 172),
                  child: LibraryCategorySidebar(
                    selectedCategory: _selectedCategory,
                    categoryCounts: _categoryCounts,
                    onCategorySelected: _selectCategory,
                  ),
                ),

                SizedBox(width: ResponsiveUtils.width(context, 10)),

                // MIDDLE: SEARCH + WORD CARDS WITH TTS BUTTONS
                SizedBox(
                  width: ResponsiveUtils.width(context, 336),
                  child: LibraryWordList(
                    activeCategory: _selectedCategory,
                    words: visibleWords,
                    selectedWordId: activeWord.id,
                    speakingKey: _speakingKey,
                    searchController: _searchController,
                    onSearchChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                        final filtered = _visibleWords;
                        if (filtered.isNotEmpty &&
                            !filtered.any((w) => w.id == _selectedWordId)) {
                          _selectedWordId = filtered.first.id;
                        }
                      });
                    },
                    onClearSearch: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    onWordSelected: (word) {
                      setState(() => _selectedWordId = word.id);
                    },
                    onSpeakWord: (word) {
                      setState(() => _selectedWordId = word.id);
                      _speak(word.spanish, 'word:${word.id}');
                    },
                  ),
                ),

                SizedBox(width: ResponsiveUtils.width(context, 10)),

                // RIGHT: STUDY PANEL WITH WORD & EXAMPLE TTS
                Expanded(
                  child: LibraryWordDetailPanel(
                    word: activeWord,
                    isSpeakingWord: _speakingKey == 'word:${activeWord.id}',
                    isSpeakingExample:
                        _speakingKey == 'example:${activeWord.id}',
                    hasPrevious: activeIndex > 0,
                    hasNext: activeIndex != -1 &&
                        activeIndex < visibleWords.length - 1,
                    onSpeakWord: () =>
                        _speak(activeWord.spanish, 'word:${activeWord.id}'),
                    onSpeakExample: () => _speak(
                      activeWord.exampleSpanish,
                      'example:${activeWord.id}',
                    ),
                    onToggleMastered: () => _toggleMastered(activeWord),
                    onPrevious: () => _stepSelection(-1, visibleWords),
                    onNext: () => _stepSelection(1, visibleWords),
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
