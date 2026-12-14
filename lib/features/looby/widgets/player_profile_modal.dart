import 'dart:io';

import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/models/player_data_models.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/authentication/widgets/terms_privacy_dialog.dart';
import 'package:battlelingual/features/looby/controller/player_profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Opens the clickable Profile, Cloud Backup/Restore Log, Battle Reports,
/// Notifications & Security Hub modal from the Lobby.
Future<void> showPlayerProfileModal(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const _PlayerProfileModal(),
  );
}

class _PlayerProfileModal extends StatefulWidget {
  const _PlayerProfileModal();

  @override
  State<_PlayerProfileModal> createState() => _PlayerProfileModalState();
}

class _PlayerProfileModalState extends State<_PlayerProfileModal> {
  late final PlayerProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PlayerProfileController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'Never yet';
    final local = dt.toLocal();
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$m-$d $h:$min';
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: ResponsiveUtils.width(ctx, 390),
          ),
          child: AppPaintedPanel(
            padding: ResponsiveUtils.paddingAll(ctx, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: 'Sign Out of Account?',
                  fontSize: ResponsiveUtils.fontSize(ctx, 15.5),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                ),
                SizedBox(height: ResponsiveUtils.height(ctx, 8)),
                AppText(
                  text:
                      'Your coins, gems, and progress are safely stored on this phone and synced online whenever connected. Are you sure you want to log out?',
                  fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                  color: Colors.white.withValues(alpha: 0.9),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: ResponsiveUtils.height(ctx, 14)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppPaintedButton(
                      height: ResponsiveUtils.height(ctx, 36),
                      width: ResponsiveUtils.width(ctx, 100),
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: AppText(
                        text: 'Cancel',
                        fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(ctx, 8)),
                    AppPaintedButton(
                      height: ResponsiveUtils.height(ctx, 36),
                      width: ResponsiveUtils.width(ctx, 115),
                      backgroundColors: const [
                        AppColors.error,
                        Color(0xFF7D1119),
                      ],
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: AppText(
                        text: 'Sign Out',
                        fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    await _controller.signOut();
    if (!mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.signIn, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (screenH - viewInsetBottom - 16).clamp(
      170.0,
      440.0,
    );

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final state = _controller.gameState;
        final unread = state.unreadNotificationCount;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(
            horizontal: ResponsiveUtils.width(context, 24),
            vertical: viewInsetBottom > 40
                ? 6
                : ResponsiveUtils.height(context, 14),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: ResponsiveUtils.width(context, 700),
                  maxHeight: availableHeight,
                ),
                child: AppPaintedPanel(
                  padding: ResponsiveUtils.paddingAll(
                    context,
                    viewInsetBottom > 40 ? 10 : 14,
                  ),
                  borderWidth: 3.5,
                  cornerLength: 16,
                  child: Column(
                    children: [
                      // Header bar (right padding reserves space for close button)
                      Padding(
                        padding: const EdgeInsets.only(right: 36),
                        child: Row(
                          children: [
                            Icon(
                              Icons.shield_moon_rounded,
                              color: AppColors.accentGold,
                              size: ResponsiveUtils.scale(context, 22),
                            ),
                            SizedBox(width: ResponsiveUtils.width(context, 8)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text: 'Player Profile & Cloud Backup',
                                    fontSize:
                                        ResponsiveUtils.fontSize(context, 15.5),
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accentGold,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  AppText(
                                    text: state.email.isNotEmpty
                                        ? '${state.email} • ${state.isOnline ? "Online" : "Offline (Saved on Phone)"}'
                                        : state.isOnline
                                            ? 'Online • Cloud Backup Ready'
                                            : 'Offline Mode • Saved on Phone',
                                    fontSize:
                                        ResponsiveUtils.fontSize(context, 9.8),
                                    color: Colors.white70,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: ResponsiveUtils.height(context, 6)),
                      // Navigation Tabs
                      Row(
                        children: [
                          _tabChip(0, Icons.person_rounded, 'Profile'),
                          SizedBox(width: ResponsiveUtils.width(context, 6)),
                          _tabChip(1, Icons.cloud_sync_rounded, 'Backup & Logs'),
                          SizedBox(width: ResponsiveUtils.width(context, 6)),
                          _tabChip(2, Icons.analytics_rounded, 'Battle Reports'),
                          SizedBox(width: ResponsiveUtils.width(context, 6)),
                          _tabChip(
                            3,
                            Icons.notifications_active_rounded,
                            unread > 0 ? 'Security ($unread)' : 'Security',
                          ),
                        ],
                      ),
                      if (_controller.bannerMessage != null) ...[
                        SizedBox(height: ResponsiveUtils.height(context, 6)),
                        _buildBanner(context),
                      ],
                      SizedBox(height: ResponsiveUtils.height(context, 8)),
                      // Only lay out the active tab so keyboard shrinkage never overflows hidden tabs.
                      Expanded(
                        child: switch (_controller.selectedTab) {
                          0 => _buildProfileTab(context),
                          1 => _buildSyncLogsTab(context),
                          2 => _buildReportsTab(context),
                          _ => _buildSecurityTab(context),
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: -2,
                right: -2,
                child: Material(
                  color: Colors.transparent,
                  child: IconButton(
                    key: const ValueKey('player_profile_close_button'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    tooltip: 'Close',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBanner(BuildContext context) {
    final isErr = _controller.bannerIsError;
    return Container(
      width: double.infinity,
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: (isErr ? AppColors.error : AppColors.success)
            .withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isErr ? AppColors.error : AppColors.success,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isErr
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 16,
            color:
                isErr ? const Color(0xFFFF9B9B) : const Color(0xFF9DF2A8),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: AppText(
              text: _controller.bannerMessage!,
              fontSize: ResponsiveUtils.fontSize(context, 10.5),
              color: Colors.white,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabChip(int index, IconData icon, String label) {
    final selected = _controller.selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _controller.selectTab(index),
        child: Container(
          padding: ResponsiveUtils.paddingSymmetric(
            context,
            horizontal: 6,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accentGold.withValues(alpha: 0.22)
                : Colors.black.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? AppColors.accentGold : Colors.white24,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: ResponsiveUtils.scale(context, 14),
                color: selected ? AppColors.accentGold : Colors.white70,
              ),
              SizedBox(width: ResponsiveUtils.width(context, 4)),
              Flexible(
                child: AppText(
                  text: label,
                  fontSize: ResponsiveUtils.fontSize(context, 10.5),
                  fontWeight: FontWeight.bold,
                  color: selected ? AppColors.accentGold : Colors.white70,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPreview(BuildContext context) {
    final state = _controller.gameState;
    final bytes = state.avatarBytes;
    final path = state.profile?.avatarPath;
    Widget img;
    if (bytes != null && bytes.isNotEmpty) {
      img = Image.memory(bytes, fit: BoxFit.cover);
    } else if (path != null && path.isNotEmpty && File(path).existsSync()) {
      img = Image.file(File(path), fit: BoxFit.cover);
    } else {
      img = Image.asset(AssetPaths.profileImage, fit: BoxFit.cover);
    }
    return Container(
      width: ResponsiveUtils.scale(context, 78),
      height: ResponsiveUtils.scale(context, 78),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.accentGold, width: 2.5),
      ),
      child: ClipOval(child: img),
    );
  }

  Widget _buildProfileTab(BuildContext context) {
    final state = _controller.gameState;
    final p = state.profile;
    final hasCustomAvatar =
        (state.avatarBytes?.isNotEmpty ?? false) ||
        (p?.avatarPath?.isNotEmpty ?? false);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: ResponsiveUtils.width(context, 195),
          child: Container(
            padding: ResponsiveUtils.paddingAll(context, 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.accentGold.withValues(alpha: 0.4),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildAvatarPreview(context),
                  SizedBox(height: ResponsiveUtils.height(context, 8)),
                  Row(
                    children: [
                      Expanded(
                        child: AppPaintedButton(
                          height: ResponsiveUtils.height(context, 32),
                          padding: EdgeInsets.zero,
                          onPressed: () =>
                              _controller.pickAvatar(ImageSource.camera),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.photo_camera_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              AppText(
                                text: 'Camera',
                                fontSize: ResponsiveUtils.fontSize(context, 10),
                                fontWeight: FontWeight.bold,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: ResponsiveUtils.width(context, 6)),
                      Expanded(
                        child: AppPaintedButton(
                          height: ResponsiveUtils.height(context, 32),
                          padding: EdgeInsets.zero,
                          onPressed: () =>
                              _controller.pickAvatar(ImageSource.gallery),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.photo_library_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              AppText(
                                text: 'Browse',
                                fontSize: ResponsiveUtils.fontSize(context, 10),
                                fontWeight: FontWeight.bold,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hasCustomAvatar) ...[
                    SizedBox(height: ResponsiveUtils.height(context, 6)),
                    TextButton.icon(
                      onPressed: _controller.removeAvatar,
                      icon: const Icon(
                        Icons.hide_image_outlined,
                        size: 14,
                        color: Colors.white70,
                      ),
                      label: AppText(
                        text: 'Remove Photo',
                        fontSize: ResponsiveUtils.fontSize(context, 9.5),
                        color: Colors.white70,
                      ),
                    ),
                  ],
                  SizedBox(height: ResponsiveUtils.height(context, 10)),
                  AppPaintedButton(
                    height: ResponsiveUtils.height(context, 34),
                    width: double.infinity,
                    backgroundColors: const [
                      AppColors.error,
                      Color(0xFF7D1119),
                    ],
                    onPressed: _confirmSignOut,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        AppText(
                          text: 'Log Out',
                          fontSize: ResponsiveUtils.fontSize(context, 11),
                          fontWeight: FontWeight.bold,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 10)),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: 'Adventurer Username',
                  fontSize: ResponsiveUtils.fontSize(context, 11.5),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                ),
                SizedBox(height: ResponsiveUtils.height(context, 4)),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller.usernameController,
                        maxLength: 20,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: ResponsiveUtils.fontSize(context, 12.5),
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          filled: true,
                          fillColor: Colors.black.withValues(alpha: 0.35),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: AppColors.accentGold.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: AppColors.accentGold,
                              width: 1.6,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(context, 8)),
                    AppPaintedButton(
                      height: ResponsiveUtils.height(context, 36),
                      width: ResponsiveUtils.width(context, 92),
                      backgroundColors: AppColors.paintedGoldBackgroundColor,
                      onPressed: _controller.saveUsername,
                      child: AppText(
                        text: 'Save',
                        fontSize: ResponsiveUtils.fontSize(context, 11.5),
                        fontWeight: FontWeight.bold,
                        color: AppColors.textOnParchment,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveUtils.height(context, 8)),
                InkWell(
                  onTap: () => _controller.toggleAutoSync(!state.autoSyncEnabled),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: ResponsiveUtils.paddingSymmetric(
                      context,
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: state.autoSyncEnabled
                            ? AppColors.accentGold.withValues(alpha: 0.7)
                            : Colors.white24,
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: state.autoSyncEnabled,
                          onChanged: (v) =>
                              _controller.toggleAutoSync(v ?? true),
                          activeColor: AppColors.accentGold,
                          checkColor: AppColors.textOnParchment,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text:
                                    'Auto-sync when internet connection is detected',
                                fontSize:
                                    ResponsiveUtils.fontSize(context, 11),
                                fontWeight: FontWeight.bold,
                              ),
                              AppText(
                                text:
                                    'Automatically saves & syncs your progress online whenever internet returns.',
                                fontSize: ResponsiveUtils.fontSize(
                                  context,
                                  9.5,
                                ),
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: ResponsiveUtils.height(context, 8)),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _miniInfoPill(
                      context,
                      'Last Backup',
                      _formatDateTime(state.lastBackupAt),
                    ),
                    _miniInfoPill(
                      context,
                      'Last Restore',
                      _formatDateTime(state.lastRestoreAt),
                    ),
                    _miniInfoPill(
                      context,
                      'Battles Won',
                      '${p?.battlesWon ?? 0}',
                    ),
                    _miniInfoPill(
                      context,
                      'Best Streak',
                      '${p?.bestStreak ?? 0} words',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSyncLogsTab(BuildContext context) {
    final state = _controller.gameState;
    final filteredLogs = _controller.filteredLogs;

    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _miniInfoPill(
                  context,
                  'Last Cloud Backup',
                  _formatDateTime(state.lastBackupAt),
                ),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              Expanded(
                child: _miniInfoPill(
                  context,
                  'Last Cloud Restore',
                  _formatDateTime(state.lastRestoreAt),
                ),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 8)),
              AppPaintedButton(
                height: ResponsiveUtils.height(context, 34),
                width: ResponsiveUtils.width(context, 108),
                backgroundColors: AppColors.paintedGoldBackgroundColor,
                onPressed: _controller.syncBusy ? null : _controller.runBackup,
                child: AppText(
                  text: _controller.syncBusy ? 'Syncing...' : 'Backup Now',
                  fontSize: ResponsiveUtils.fontSize(context, 10.5),
                  fontWeight: FontWeight.bold,
                  color: AppColors.textOnParchment,
                ),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 6)),
              AppPaintedButton(
                height: ResponsiveUtils.height(context, 34),
                width: ResponsiveUtils.width(context, 102),
                onPressed:
                    _controller.syncBusy ? null : _controller.runRestore,
                child: AppText(
                  text: 'Restore',
                  fontSize: ResponsiveUtils.fontSize(context, 10.5),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          Row(
            children: [
              SizedBox(
                width: ResponsiveUtils.width(context, 190),
                child: TextField(
                  controller: _controller.logSearchController,
                  onChanged: (_) => _controller.refreshFilters(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: ResponsiveUtils.fontSize(context, 11),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search sync/activity logs...',
                    hintStyle: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 16,
                      color: Colors.white70,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 7),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: 0.3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(width: ResponsiveUtils.width(context, 8)),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final pair in const [
                        ('all', 'All'),
                        ('backup', 'Backup'),
                        ('restore', 'Restore'),
                        ('device_transfer', 'Devices'),
                        ('auth', 'Auth'),
                        ('battle', 'Battle'),
                        ('shop', 'Shop'),
                        ('security', 'Security'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              pair.$2,
                              style: const TextStyle(fontSize: 10.5),
                            ),
                            selected: _controller.logFilter == pair.$1,
                            selectedColor: AppColors.accentGold,
                            backgroundColor: Colors.black38,
                            labelStyle: TextStyle(
                              color: _controller.logFilter == pair.$1
                                  ? AppColors.textOnParchment
                                  : Colors.white70,
                              fontWeight: FontWeight.bold,
                            ),
                            onSelected: (_) =>
                                _controller.setLogFilter(pair.$1),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          if (filteredLogs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: AppText(
                text: 'No sync or activity logs match your filter.',
                fontSize: ResponsiveUtils.fontSize(context, 11.5),
                color: Colors.white60,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredLogs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 5),
              itemBuilder: (context, index) =>
                  _buildLogRow(context, filteredLogs[index]),
            ),
        ],
      ),
    );
  }

  Widget _buildReportsTab(BuildContext context) {
    final state = _controller.gameState;
    final reports = _controller.filteredReports;

    final totalWins = state.battleReports.where((r) => r.isVictory).length;
    final totalCorrect = state.battleReports.fold<int>(
      0,
      (s, r) => s + r.correctAnswers,
    );
    final totalWrong = state.battleReports.fold<int>(
      0,
      (s, r) => s + r.wrongAnswers,
    );
    final accuracy = (totalCorrect + totalWrong) == 0
        ? 0
        : ((totalCorrect * 100) / (totalCorrect + totalWrong)).round();

    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            children: [
              _miniInfoPill(
                context,
                'Recorded Runs',
                '${state.battleReports.length}',
              ),
              const SizedBox(width: 6),
              _miniInfoPill(context, 'Victories', '$totalWins'),
              const SizedBox(width: 6),
              _miniInfoPill(context, 'Word Accuracy', '$accuracy%'),
              const Spacer(),
              if (state.battleReports.isNotEmpty)
                TextButton.icon(
                  onPressed: _controller.clearAllReports,
                  icon: const Icon(
                    Icons.delete_sweep_rounded,
                    size: 16,
                    color: Color(0xFFFF8A8A),
                  ),
                  label: AppText(
                    text: 'Clear All',
                    fontSize: ResponsiveUtils.fontSize(context, 10.5),
                    color: const Color(0xFFFF8A8A),
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 5)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller.reportSearchController,
                  onChanged: (_) => _controller.refreshFilters(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: ResponsiveUtils.fontSize(context, 11),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Filter by arena or topic...',
                    hintStyle: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 16,
                      color: Colors.white70,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 7),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: 0.3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('All', style: TextStyle(fontSize: 10.5)),
                selected: _controller.reportOutcomeFilter == null,
                selectedColor: AppColors.accentGold,
                backgroundColor: Colors.black38,
                labelStyle: TextStyle(
                  color: _controller.reportOutcomeFilter == null
                      ? AppColors.textOnParchment
                      : Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
                onSelected: (_) => _controller.setReportOutcomeFilter(null),
              ),
              const SizedBox(width: 4),
              ChoiceChip(
                label: const Text('Victories', style: TextStyle(fontSize: 10.5)),
                selected: _controller.reportOutcomeFilter == true,
                selectedColor: AppColors.success,
                backgroundColor: Colors.black38,
                labelStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                onSelected: (_) => _controller.setReportOutcomeFilter(true),
              ),
              const SizedBox(width: 4),
              ChoiceChip(
                label: const Text('Defeats', style: TextStyle(fontSize: 10.5)),
                selected: _controller.reportOutcomeFilter == false,
                selectedColor: AppColors.error,
                backgroundColor: Colors.black38,
                labelStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                onSelected: (_) => _controller.setReportOutcomeFilter(false),
              ),
            ],
          ),
          SizedBox(height: ResponsiveUtils.height(context, 6)),
          if (reports.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: AppText(
                text: 'Play a battle stage to record detailed reports here!',
                fontSize: ResponsiveUtils.fontSize(context, 11.5),
                color: Colors.white60,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: reports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 5),
              itemBuilder: (context, index) {
                final r = reports[index];
                return Container(
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: (r.isVictory ? AppColors.success : AppColors.error)
                          .withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        r.isVictory
                            ? Icons.emoji_events_rounded
                            : Icons.cancel_rounded,
                        color: r.isVictory
                            ? AppColors.accentGold
                            : const Color(0xFFFF8A8A),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text:
                                  '${r.isVictory ? "Victory" : "Defeat"} • ${r.mapName} (${r.topicLabel})',
                              fontSize: ResponsiveUtils.fontSize(context, 11),
                              fontWeight: FontWeight.bold,
                            ),
                            AppText(
                              text:
                                  '${r.monstersDefeated}/${r.totalMonsters} monsters • ${r.correctAnswers}✓ / ${r.wrongAnswers}✗ • +${r.coinsEarned}c +${r.gemsEarned}g • ${_formatDateTime(r.createdAt)}',
                              fontSize: ResponsiveUtils.fontSize(context, 9.5),
                              color: Colors.white70,
                            ),
                          ],
                        ),
                      ),
                      if (r.id != null)
                        IconButton(
                          onPressed: () => _controller.deleteReport(r.id!),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: Colors.white60,
                          ),
                          tooltip: 'Delete Report',
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSecurityTab(BuildContext context) {
    final state = _controller.gameState;
    final notifications = state.activityLogs.take(20).toList();
    final rawDev = state.deviceId ?? 'local';
    final shortDev = rawDev.length > 8 ? '${rawDev.substring(0, 8)}...' : rawDev;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        text: 'Notifications & Alerts',
                        fontSize: ResponsiveUtils.fontSize(context, 11.5),
                        fontWeight: FontWeight.bold,
                        color: AppColors.accentGold,
                      ),
                    ),
                    TextButton(
                      onPressed: () => showTermsAndPrivacyDialog(context),
                      child: AppText(
                        text: 'Privacy Policy',
                        fontSize: ResponsiveUtils.fontSize(context, 10),
                        color: AppColors.highlightCyan,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
                if (notifications.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: AppText(
                        text: 'No alerts yet.',
                        fontSize: ResponsiveUtils.fontSize(context, 11),
                        color: Colors.white60,
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: notifications.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemBuilder: (context, index) =>
                        _buildLogRow(context, notifications[index]),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 10)),
        SizedBox(
          width: ResponsiveUtils.width(context, 250),
          child: Container(
            padding: ResponsiveUtils.paddingAll(context, 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.accentGold.withValues(alpha: 0.4),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: 'Single-Device Guard: Active',
                    fontSize: ResponsiveUtils.fontSize(context, 11),
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF9DF2A8),
                  ),
                  AppText(
                    text: 'Device Code: $shortDev',
                    fontSize: ResponsiveUtils.fontSize(context, 9.5),
                    color: Colors.white70,
                  ),
                  Divider(
                    color: AppColors.accentGold.withValues(alpha: 0.35),
                    height: 14,
                  ),
                  AppText(
                    text: 'Report Security Incident',
                    fontSize: ResponsiveUtils.fontSize(context, 11),
                    fontWeight: FontWeight.bold,
                    color: AppColors.accentGold,
                  ),
                  const SizedBox(height: 5),
                  DropdownButtonFormField<String>(
                    initialValue: _controller.securityCategory,
                    dropdownColor: AppColors.backgroundDark,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      filled: true,
                      fillColor: Colors.black38,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Unauthorized Login',
                        child: Text('Unauthorized Login'),
                      ),
                      DropdownMenuItem(
                        value: 'Sync Conflict / Missing Data',
                        child: Text('Sync Conflict / Missing Data'),
                      ),
                      DropdownMenuItem(
                        value: 'Bug / Exploit Report',
                        child: Text('Bug / Exploit Report'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) _controller.setSecurityCategory(v);
                    },
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _controller.securityDescController,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                    decoration: InputDecoration(
                      hintText: 'Describe the issue cleanly...',
                      hintStyle: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10.5,
                      ),
                      filled: true,
                      fillColor: Colors.black38,
                      contentPadding: const EdgeInsets.all(8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppPaintedButton(
                    height: ResponsiveUtils.height(context, 32),
                    width: double.infinity,
                    backgroundColors: AppColors.paintedGoldBackgroundColor,
                    onPressed: _controller.submitSecurityReport,
                    child: AppText(
                      text: 'Submit Report',
                      fontSize: ResponsiveUtils.fontSize(context, 10.5),
                      fontWeight: FontWeight.bold,
                      color: AppColors.textOnParchment,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogRow(BuildContext context, ActivityLogRecord log) {
    final statusColor = log.status == 'error'
        ? const Color(0xFFFF8A8A)
        : log.status == 'warning'
            ? AppColors.accentAmber
            : const Color(0xFF9DF2A8);
    return Container(
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: '${log.title}  •  ${_formatDateTime(log.createdAt)}',
                  fontSize: ResponsiveUtils.fontSize(context, 10.2),
                  fontWeight: FontWeight.bold,
                ),
                AppText(
                  text: log.details,
                  fontSize: ResponsiveUtils.fontSize(context, 9.3),
                  color: Colors.white70,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniInfoPill(BuildContext context, String label, String value) {
    return Container(
      padding: ResponsiveUtils.paddingSymmetric(
        context,
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            text: label,
            fontSize: ResponsiveUtils.fontSize(context, 8.8),
            color: AppColors.accentGold,
            fontWeight: FontWeight.bold,
          ),
          AppText(
            text: value,
            fontSize: ResponsiveUtils.fontSize(context, 10.2),
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
