import 'dart:convert';
import 'dart:typed_data';

import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/features/library/models/library_word_item.dart';
import 'package:flutter/material.dart';

/// Displays a topic's small custom image (`https://` URL or data-URI/base64)
/// when configured in the admin portal, falling back to the common/starter
/// vector icon if unset or invalid.
class TopicIconBadge extends StatelessWidget {
  final LibraryTopic topic;
  final double size;
  final Color? fallbackColor;
  final double borderRadius;

  const TopicIconBadge({
    super.key,
    required this.topic,
    this.size = 18,
    this.fallbackColor,
    this.borderRadius = 5,
  });

  static Uint8List? tryDecodeImageBytes(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      String payload = trimmed;
      if (trimmed.startsWith('data:image/')) {
        final commaIdx = trimmed.indexOf(',');
        if (commaIdx == -1 || commaIdx + 1 >= trimmed.length) return null;
        payload = trimmed.substring(commaIdx + 1);
      }
      final normalized = base64.normalize(
        payload.replaceAll(RegExp(r'\s+'), ''),
      );
      return base64Decode(normalized);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final raw = topic.iconImage.trim();
    final fallback = Icon(
      topic.fallbackIcon,
      size: size,
      color: fallbackColor ?? topic.accentColor,
    );

    if (raw.isEmpty) {
      return fallback;
    }

    if (raw.startsWith('https://') || raw.startsWith('http://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.network(
          raw,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }

    final bytes = tryDecodeImageBytes(raw);
    if (bytes == null || bytes.isEmpty) {
      return fallback;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Framed container variant for topic cards that adds subtle accent border.
class TopicFramedIcon extends StatelessWidget {
  final LibraryTopic topic;
  final double iconSize;
  final double padding;

  const TopicFramedIcon({
    super.key,
    required this.topic,
    this.iconSize = 18,
    this.padding = 4,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = topic.iconImage.trim().isNotEmpty;
    return Container(
      padding: EdgeInsets.all(hasImage ? padding * 0.45 : padding),
      decoration: BoxDecoration(
        color: topic.accentColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: topic.accentColor.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: TopicIconBadge(
        topic: topic,
        size: hasImage ? iconSize + padding : iconSize,
        fallbackColor: topic.accentColor,
        borderRadius: 4,
      ),
    );
  }
}

/// Default warm tint used when rendering a neutral common topic icon badge.
Color resolveTopicColor(LibraryTopic topic, {bool selected = false}) =>
    selected ? AppColors.textOnParchment : topic.accentColor;
