import 'package:battlelingual/core/components/app_center_toast.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/library/controller/library_controller.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/widgets/library_background.dart';
import 'package:battlelingual/features/library/widgets/library_category_sidebar.dart';
import 'package:battlelingual/features/library/widgets/library_header.dart';
import 'package:battlelingual/features/library/widgets/library_word_detail_panel.dart';
import 'package:battlelingual/features/library/widgets/library_word_list.dart';
import 'package:battlelingual/features/tutorial/controller/tutorial_controller.dart';
import 'package:battlelingual/features/tutorial/widgets/interactive_tutorial_modal.dart';
import 'package:flutter/material.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    this.initialCategory,
    this.initialTopicId,
  });

  final LibraryCategory? initialCategory;
  final String? initialTopicId;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late final LibraryController _controller;
  final GlobalKey _backTourKey = GlobalKey();
  final GlobalKey _speakTourKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller = LibraryController(
      initialCategory: widget.initialCategory,
      initialTopicId: widget.initialTopicId,
    );
    _controller.onSpeechError = (message) {
      if (!mounted) return;
      showCenterNoticeModal(
        context,
        message: 'Speech unavailable: $message',
        tone: AppNoticeTone.error,
      );
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleExitLibrary() {
    TutorialController.instance.handleScreenExited(
      screenSteps: const {
        TutorialTourStep.libraryListen,
        TutorialTourStep.libraryBack,
      },
      fallbackStep: TutorialTourStep.lobbyPlay,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _handleExitLibrary();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final visibleWords = _controller.visibleWords;
            final activeWord = _controller.selectedWord;
            final activeIndex =
                visibleWords.indexWhere((word) => word.id == activeWord.id);

            return Stack(
              fit: StackFit.expand,
              children: [
                const LibraryBackground(),
                SafeArea(
                  child: Padding(
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: ResponsiveUtils.height(context, 48),
                          child: LibraryHeader(
                            backButtonKey: _backTourKey,
                            onBackPressed: () => Navigator.of(context).pop(),
                            masteredCount: _controller.masteredCount,
                            totalCount: _controller.totalWordCount,
                            isSlowSpeech: _controller.isSlowSpeech,
                            onToggleSpeechSpeed: _controller.toggleSpeechSpeed,
                          ),
                        ),
                        SizedBox(height: ResponsiveUtils.height(context, 8)),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 21,
                                child: LibraryCategorySidebar(
                                  topics: _controller.topics,
                                  selectedTopicId: _controller.selectedTopicId,
                                  topicCounts: _controller.topicCounts,
                                  onTopicSelected: _controller.selectTopic,
                                ),
                              ),
                              SizedBox(width: ResponsiveUtils.width(context, 10)),
                              Expanded(
                                flex: 39,
                                child: LibraryWordList(
                                  activeCategory: _controller.selectedCategory,
                                  activeTopic: _controller.selectedTopic,
                                  words: visibleWords,
                                  selectedWordId: activeWord.id,
                                  speakingKey: _controller.speakingKey,
                                  searchController: _controller.searchController,
                                  onSearchChanged: _controller.updateSearch,
                                  onClearSearch: _controller.clearSearch,
                                  onWordSelected: (word) =>
                                      _controller.selectWord(word.id),
                                  onSpeakWord: (word) {
                                    _controller.selectWord(word.id);
                                    _controller.speak(
                                      word.spanish,
                                      'word:${word.id}',
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: ResponsiveUtils.width(context, 10)),
                              Expanded(
                                flex: 40,
                                child: LibraryWordDetailPanel(
                                  speakButtonKey: _speakTourKey,
                                  word: activeWord,
                                  isSpeakingWord: _controller.speakingKey ==
                                      'word:${activeWord.id}',
                                  isSpeakingExample: _controller.speakingKey ==
                                      'example:${activeWord.id}',
                                  hasPrevious: activeIndex > 0,
                                  hasNext: activeIndex != -1 &&
                                      activeIndex < visibleWords.length - 1,
                                  onSpeakWord: () {
                                    _controller.speak(
                                      activeWord.spanish,
                                      'word:${activeWord.id}',
                                    );
                                    TutorialController.instance.advanceFromStep(
                                      TutorialTourStep.libraryListen,
                                      next: TutorialTourStep.libraryBack,
                                    );
                                  },
                                  onSpeakExample: () => _controller.speak(
                                    activeWord.exampleSpanish,
                                    'example:${activeWord.id}',
                                  ),
                                  onToggleMastered: () =>
                                      _controller.toggleMastered(activeWord),
                                  onPrevious: () => _controller.stepSelection(-1),
                                  onNext: () => _controller.stepSelection(1),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                GuidedTourLayer(
                  targets: [
                    TourTargetSpec(
                      step: TutorialTourStep.libraryListen,
                      targetKey: _speakTourKey,
                      icon: Icons.record_voice_over_rounded,
                      accentColor: AppColors.highlightCyan,
                      title: 'Listen & Practice Words',
                      message:
                          'Pick topics on the left, read the sound clue, and tap PRONOUNCE (ES) here to hear real Spanish speech!',
                      tapPrompt: 'Tap Pronounce!',
                      nextButtonLabel: 'Next →',
                      onNextPressed: () => TutorialController.instance.goToStep(
                        TutorialTourStep.libraryBack,
                      ),
                    ),
                    TourTargetSpec(
                      step: TutorialTourStep.libraryBack,
                      targetKey: _backTourKey,
                      icon: Icons.arrow_back_rounded,
                      title: 'Return to the Lobby',
                      message:
                          'Awesome! Now tap the Back button to head back to the Lobby and jump into a real battle.',
                      tapPrompt: 'Tap Back!',
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
