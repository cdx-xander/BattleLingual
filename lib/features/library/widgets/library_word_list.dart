import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:battlelingual/features/library/widgets/library_word_card.dart';
import 'package:flutter/material.dart';

class LibraryWordList extends StatelessWidget {
  final LibraryCategory? activeCategory;
  final LibraryTopic? activeTopic;
  final List<LibraryWordItem> words;
  final String selectedWordId;
  final String? speakingKey;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<LibraryWordItem> onWordSelected;
  final ValueChanged<LibraryWordItem> onSpeakWord;

  const LibraryWordList({
    super.key,
    this.activeCategory,
    this.activeTopic,
    required this.words,
    required this.selectedWordId,
    required this.speakingKey,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onWordSelected,
    required this.onSpeakWord,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search Input Frame
        AppPaintedPanel(
          height: ResponsiveUtils.height(context, 38),
          cornerLength: ResponsiveUtils.scale(context, 10),
          borderWidth: ResponsiveUtils.scale(context, 2),
          padding: ResponsiveUtils.paddingSymmetric(
            context,
            horizontal: 10,
            vertical: 2,
          ),
          child: Row(
            children: [
              Icon(
                Icons.search_rounded,
                color: AppColors.accentGold,
                size: ResponsiveUtils.scale(context, 16),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: ResponsiveUtils.fontSize(context, 11.5),
                  ),
                  cursorColor: AppColors.accentGold,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText:
                        'Search ${activeTopic?.label ?? activeCategory?.label ?? 'Spanish'} (ES or EN)...',
                    hintStyle: TextStyle(
                      color: AppColors.textPrimary.withValues(alpha: 0.55),
                      fontSize: ResponsiveUtils.fontSize(context, 11),
                    ),
                  ),
                ),
              ),
              if (searchController.text.isNotEmpty)
                GestureDetector(
                  onTap: onClearSearch,
                  child: Icon(
                    Icons.close_rounded,
                    color: AppColors.textPrimary.withValues(alpha: 0.75),
                    size: ResponsiveUtils.scale(context, 15),
                  ),
                ),
            ],
          ),
        ),

        SizedBox(height: ResponsiveUtils.height(context, 6)),

        // Word List Panel
        Expanded(
          child: AppPaintedPanel(
            cornerLength: ResponsiveUtils.scale(context, 14),
            borderWidth: ResponsiveUtils.scale(context, 2.8),
            padding: ResponsiveUtils.paddingAll(context, 8),
            child: words.isEmpty
                ? Center(
                    child: AppText(
                      text: 'No matching Spanish words found.',
                      color: AppColors.textPrimary.withValues(alpha: 0.8),
                      fontSize: ResponsiveUtils.fontSize(context, 12.5),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: words.length,
                    separatorBuilder: (context, index) => SizedBox(
                      height: ResponsiveUtils.height(context, 6),
                    ),
                    itemBuilder: (context, index) {
                      final word = words[index];
                      return LibraryWordCard(
                        word: word,
                        isSelected: word.id == selectedWordId,
                        isSpeaking: speakingKey == 'word:${word.id}',
                        onTap: () => onWordSelected(word),
                        onSpeakPressed: () => onSpeakWord(word),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
