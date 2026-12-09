
import 'dart:io';
import 'dart:typed_data';

import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

class LobbyPlayerProfile extends StatelessWidget {
  final String username;
  final String profileImage;
  final double currentExp;
  final double maxExp;
  final int level;
  final Uint8List? avatarBytes;
  final String? avatarPath;
  final int unreadNotifications;
  final bool? isOnline;
  final VoidCallback? onTap;

  const LobbyPlayerProfile({
    super.key,
    this.username = 'username',
    this.profileImage = AssetPaths.profileImage,
    this.currentExp = 100,
    this.maxExp = 300,
    this.level = 1,
    this.avatarBytes,
    this.avatarPath,
    this.unreadNotifications = 0,
    this.isOnline,
    this.onTap,
  });

  Widget _buildAvatarImage() {
    if (avatarBytes != null && avatarBytes!.isNotEmpty) {
      return Image.memory(
        avatarBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Image.asset(profileImage, fit: BoxFit.cover),
      );
    }
    if (avatarPath != null && avatarPath!.isNotEmpty) {
      final file = File(avatarPath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Image.asset(profileImage, fit: BoxFit.cover),
        );
      }
    }
    return Image.asset(
      profileImage,
      fit: BoxFit.cover,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Stack(
      children: [
        Positioned(
          top: 0,
          bottom: 0,
          left: ResponsiveUtils.width(context, 40),
          right: 0,
          child: Padding(
            padding: ResponsiveUtils.paddingAll(context, 5),
            child: AppPaintedPanel(
              cornerLength: ResponsiveUtils.width(context, 15),
              borderWidth: ResponsiveUtils.width(context, 3),
              child: Stack(
                children: [
                  // username + level
                  Positioned(
                    top: 0,
                    height: ResponsiveUtils.height(context, 20),
                    left: ResponsiveUtils.width(context, 20),
                    right: ResponsiveUtils.width(context, 20),
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      child: AppText(
                        text: level > 1 ? '$username • Lv.$level' : username,
                        fontSize: ResponsiveUtils.fontSize(context, 10),
                        maxLines: 1,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),

                  // Optional profile chevron hint when clickable
                  if (onTap != null)
                    Positioned(
                      top: ResponsiveUtils.height(context, 2),
                      right: ResponsiveUtils.width(context, 2),
                      child: Icon(
                        Icons.manage_accounts_rounded,
                        size: ResponsiveUtils.scale(context, 13),
                        color: AppColors.accentGold,
                      ),
                    ),

                  // exp text
                  Positioned(
                    top: ResponsiveUtils.height(context, 18),
                    left: ResponsiveUtils.width(context, 20),
                    right: 0,
                    height: ResponsiveUtils.height(context, 13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          AssetPaths.expIcon,
                          width: ResponsiveUtils.scale(context, 11),
                          height: ResponsiveUtils.scale(context, 11),
                          fit: BoxFit.contain,
                        ),
                        SizedBox(width: ResponsiveUtils.width(context, 4)),
                        Expanded(
                          child: AppText(
                            color: AppColors.accentGold,
                            text: 'EXP ${currentExp.toInt()}/${maxExp.toInt()}',
                            maxLines: 1,
                            fontSize: ResponsiveUtils.fontSize(context, 9.5),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Positioned(
                    bottom: 0,
                    left: ResponsiveUtils.width(context, 20),
                    right: ResponsiveUtils.width(context, 10),
                    height: ResponsiveUtils.height(context, 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: maxExp > 0
                            ? (currentExp / maxExp).clamp(0.0, 1.0)
                            : 0,
                        minHeight: 6,
                        backgroundColor: Colors.grey,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.accentAmber,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        Positioned(
          left: 0,
          height: ResponsiveUtils.height(context, 68),
          width: ResponsiveUtils.height(context, 68),
          bottom: ResponsiveUtils.height(context, 1),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accentGold,
                      width: 2,
                    ),
                  ),
                  child: ClipOval(child: _buildAvatarImage()),
                ),
              ),
              if (isOnline != null)
                Positioned(
                  left: 2,
                  bottom: 2,
                  child: Container(
                    width: ResponsiveUtils.scale(context, 11),
                    height: ResponsiveUtils.scale(context, 11),
                    decoration: BoxDecoration(
                      color: isOnline!
                          ? const Color(0xFF4ADE80)
                          : AppColors.accentAmber,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                  ),
                ),
              if (unreadNotifications > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.accentGold,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      unreadNotifications > 9
                          ? '9+'
                          : '$unreadNotifications',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    if (onTap == null) return content;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }
}
