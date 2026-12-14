import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/components/topic_icon_badge.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:flutter/material.dart';

class LibraryCategorySidebar extends StatelessWidget {
  final List<LibraryTopic> topics;
  final String selectedTopicId;
  final Map<String, int> topicCounts;
  final ValueChanged<String> onTopicSelected;

  const LibraryCategorySidebar({
    super.key,
    required this.topics,
    required this.selectedTopicId,
    required this.topicCounts,
    required this.onTopicSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      cornerLength: ResponsiveUtils.scale(context, 14),
      borderWidth: ResponsiveUtils.scale(context, 2.8),
      padding: ResponsiveUtils.paddingAll(context, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: ResponsiveUtils.paddingOnly(
              context,
              left: 4,
              bottom: 6,
            ),
            child: AppText(
              text: 'TOPICS',
              fontSize: ResponsiveUtils.fontSize(context, 10.5),
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: AppColors.accentGold,
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: topics.length,
              separatorBuilder: (context, index) => SizedBox(
                height: ResponsiveUtils.height(context, 5),
              ),
              itemBuilder: (context, index) {
                final topic = topics[index];
                final isSelected = topic.id == selectedTopicId;
                final count = topicCounts[topic.id] ?? 0;

                return AppPaintedButton(
                  height: ResponsiveUtils.height(context, 38),
                  cornerLength: ResponsiveUtils.scale(context, 8),
                  borderWidth: ResponsiveUtils.scale(context, 1.8),
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 8,
                    vertical: 3,
                  ),
                  backgroundColors: isSelected
                      ? AppColors.paintedGoldBackgroundColor
                      : null,
                  borderColors: isSelected
                      ? const [
                          AppColors.buttonGoldLight,
                          AppColors.buttonGold,
                          AppColors.buttonGoldLight,
                        ]
                      : null,
                  onPressed: () => onTopicSelected(topic.id),
                  child: Row(
                    children: [
                      TopicIconBadge(
                        topic: topic,
                        size: ResponsiveUtils.scale(context, 16),
                        fallbackColor: isSelected
                            ? AppColors.textOnParchment
                            : topic.accentColor,
                        borderRadius: 4,
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 7)),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: topic.label,
                              fontSize: ResponsiveUtils.fontSize(context, 11),
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? AppColors.textOnParchment
                                  : AppColors.textPrimary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            AppText(
                              text: topic.spanishTitle,
                              fontSize: ResponsiveUtils.fontSize(context, 8.5),
                              color: isSelected
                                  ? AppColors.textOnParchment
                                      .withValues(alpha: 0.85)
                                  : AppColors.highlightCyan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      AppText(
                        text: count.toString(),
                        fontSize: ResponsiveUtils.fontSize(context, 10),
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? AppColors.textOnParchment
                            : AppColors.accentGold,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
