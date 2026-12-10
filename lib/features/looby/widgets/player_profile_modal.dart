import 'dart:convert';
import 'dart:io';

import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/components/app_painted_button.dart';
import 'package:battlelingual/core/components/app_painted_panel.dart';
import 'package:battlelingual/core/components/app_text.dart';
import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/models/player_data_models.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/authentication/widgets/terms_privacy_dialog.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Opens the clickable Profile, Cloud Backup/Restore Log, Battle Reports,
/// Notifications & Security Hub modal from the Lobby.
Future<void> showPlayerProfileModal(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => const _PlayerProfileModal(),
  );
}

class _PlayerProfileModal extends StatefulWidget {
  const _PlayerProfileModal();

  @override
  State<_PlayerProfileModal> createState() => _PlayerProfileModalState();
}

class _PlayerProfileModalState extends State<_PlayerProfileModal> {
  final GameStateService _state = GameStateService.instance;
  final ImagePicker _picker = ImagePicker();

  int _selectedTab = 0; // 0: Profile, 1: Sync & Logs, 2: Reports, 3: Security
  late final TextEditingController _usernameController;
  final TextEditingController _logSearchController = TextEditingController();
  final TextEditingController _reportSearchController = TextEditingController();
  final TextEditingController _securityDescController = TextEditingController();

  String _logFilter = 'all';
  bool? _reportOutcomeFilter; // null = all, true = victory, false = defeat
  String _securityCategory = 'Unauthorized Login';
  String? _bannerMessage;
  bool _bannerIsError = false;
  bool _syncBusy = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: _state.username);
    _state.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    _state.removeListener(_onServiceChanged);
    _usernameController.dispose();
    _logSearchController.dispose();
    _reportSearchController.dispose();
    _securityDescController.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  void _setBanner(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _bannerMessage = message;
      _bannerIsError = isError;
    });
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

  Future<void> _saveUsername() async {
    final err = await _state.updateProfile(
      username: _usernameController.text,
    );
    if (err != null) {
      _setBanner(err, isError: true);
    } else {
      _setBanner('Adventurer name updated to ${_state.username}.');
    }
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 78,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final err = await _state.updateProfile(
        avatarPath: picked.path,
        avatarBase64: base64Encode(bytes),
      );
      if (err != null) {
        _setBanner(err, isError: true);
      } else {
        _setBanner('Profile photo updated successfully.');
      }
    } catch (_) {
      _setBanner(
        source == ImageSource.camera
            ? 'Camera is unavailable or permission was denied.'
            : 'Unable to pick photo from gallery.',
        isError: true,
      );
    }
  }

  Future<void> _runBackup() async {
    if (_syncBusy) return;
    setState(() => _syncBusy = true);
    final res = await _state.backupNow();
    if (!mounted) return;
    setState(() => _syncBusy = false);
    _setBanner(res.message, isError: !res.success);
  }

  Future<void> _runRestore() async {
    if (_syncBusy) return;
    setState(() => _syncBusy = true);
    final res = await _state.restoreNow();
    if (!mounted) return;
    setState(() => _syncBusy = false);
    if (res.success) {
      _usernameController.text = _state.username;
    }
    _setBanner(res.message, isError: !res.success);
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: ResponsiveUtils.width(ctx, 360),
          ),
          child: AppPaintedPanel(
            padding: ResponsiveUtils.paddingAll(ctx, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: 'Sign Out of Account?',
                  fontSize: ResponsiveUtils.fontSize(ctx, 15),
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentGold,
                ),
                SizedBox(height: ResponsiveUtils.height(ctx, 8)),
                AppText(
                  text:
                      'Progress stays safely saved on this phone. You can sign back in anytime.',
                  fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: ResponsiveUtils.height(ctx, 14)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppPaintedButton(
                      height: ResponsiveUtils.height(ctx, 34),
                      width: ResponsiveUtils.width(ctx, 90),
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: AppText(
                        text: 'Cancel',
                        fontSize: ResponsiveUtils.fontSize(ctx, 11.5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.width(ctx, 8)),
                    AppPaintedButton(
                      height: ResponsiveUtils.height(ctx, 34),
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
    await _state.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.signIn,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final unread = _state.unreadNotificationCount;
    final screenH = MediaQuery.sizeOf(context).height;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (screenH - viewInsetBottom - 16).clamp(170.0, 440.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: ResponsiveUtils.width(context, 24),
        vertical: viewInsetBottom > 40 ? 6 : ResponsiveUtils.height(context, 14),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ResponsiveUtils.width(context, 700),
          maxHeight: availableHeight,
        ),
        child: AppPaintedPanel(
          padding: ResponsiveUtils.paddingAll(context, viewInsetBottom > 40 ? 10 : 14),
          borderWidth: 3.5,
          cornerLength: 16,
          child: Column(
            children: [
              // Header bar
              Row(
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
                          fontSize: ResponsiveUtils.fontSize(context, 15.5),
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentGold,
                        ),
                        AppText(
                          text: _state.email.isNotEmpty
                              ? '${_state.email} • ${_state.isOnline ? "Online" : "Offline (Saved on Phone)"}'
                              : _state.isOnline
                                  ? 'Online • Cloud Backup Ready'
                                  : 'Offline Mode • Saved on Phone',
                          fontSize: ResponsiveUtils.fontSize(context, 9.8),
                          color: Colors.white70,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    tooltip: 'Close',
                  ),
                ],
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

              if (_bannerMessage != null) ...[
                SizedBox(height: ResponsiveUtils.height(context, 6)),
                Container(
                  width: double.infinity,
                  padding: ResponsiveUtils.paddingSymmetric(
                    context,
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _bannerIsError
                        ? AppColors.error.withValues(alpha: 0.25)
                        : AppColors.success.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color:
                          _bannerIsError ? AppColors.error : AppColors.success,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _bannerIsError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 16,
                        color: _bannerIsError
                            ? const Color(0xFFFF9B9B)
                            : const Color(0xFF9DF2A8),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: AppText(
                          text: _bannerMessage!,
                          fontSize: ResponsiveUtils.fontSize(context, 10.5),
                          color: Colors.white,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              SizedBox(height: ResponsiveUtils.height(context, 8)),

              // Active Tab Content
              Expanded(
                child: IndexedStack(
                  index: _selectedTab,
                  children: [
                    _buildProfileTab(context),
                    _buildSyncLogsTab(context),
                    _buildReportsTab(context),
                    _buildSecurityTab(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabChip(int index, IconData icon, String label) {
    final selected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedTab = index);
          if (index == 3 && _state.unreadNotificationCount > 0) {
            _state.markAllLogsRead();
          }
        },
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
    final bytes = _state.avatarBytes;
    final path = _state.profile?.avatarPath;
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
    final p = _state.profile;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left column: Photo + Camera / Gallery picker + Logout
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
                          onPressed: () => _pickAvatar(ImageSource.camera),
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
                          onPressed: () => _pickAvatar(ImageSource.gallery),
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
                  SizedBox(height: ResponsiveUtils.height(context, 12)),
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
        // Right column: Username editor + Auto-sync checkbox + Stats summary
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
                        controller: _usernameController,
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
                              color: AppColors.accentGold.withValues(alpha: 0.5),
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
                      onPressed: _saveUsername,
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
                // Auto-sync checkbox
                InkWell(
                  onTap: () => _state.updateProfile(
                    autoSyncEnabled: !_state.autoSyncEnabled,
                  ),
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
                        color: _state.autoSyncEnabled
                            ? AppColors.accentGold.withValues(alpha: 0.7)
                            : Colors.white24,
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _state.autoSyncEnabled,
                          onChanged: (v) => _state.updateProfile(
                            autoSyncEnabled: v ?? true,
                          ),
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
                                fontSize: ResponsiveUtils.fontSize(context, 11),
                                fontWeight: FontWeight.bold,
                              ),
                              AppText(
                                text:
                                    'Automatically saves & syncs your progress online whenever internet returns.',
                                fontSize:
                                    ResponsiveUtils.fontSize(context, 9.5),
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
                // Quick Backup/Restore timestamps + stats
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _miniInfoPill(
                      context,
                      'Last Backup',
                      _formatDateTime(_state.lastBackupAt),
                    ),
                    _miniInfoPill(
                      context,
                      'Last Restore',
                      _formatDateTime(_state.lastRestoreAt),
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
    final query = _logSearchController.text.trim().toLowerCase();
    final filteredLogs = _state.activityLogs.where((log) {
      if (_logFilter != 'all' && log.eventType != _logFilter) return false;
      if (query.isNotEmpty) {
        final hay = '${log.title} ${log.details}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        // Top Backup / Restore bar
        Row(
          children: [
            Expanded(
              child: _miniInfoPill(
                context,
                'Last Cloud Backup',
                _formatDateTime(_state.lastBackupAt),
              ),
            ),
            SizedBox(width: ResponsiveUtils.width(context, 6)),
            Expanded(
              child: _miniInfoPill(
                context,
                'Last Cloud Restore',
                _formatDateTime(_state.lastRestoreAt),
              ),
            ),
            SizedBox(width: ResponsiveUtils.width(context, 8)),
            AppPaintedButton(
              height: ResponsiveUtils.height(context, 34),
              width: ResponsiveUtils.width(context, 108),
              backgroundColors: AppColors.paintedGoldBackgroundColor,
              onPressed: _syncBusy ? null : _runBackup,
              child: AppText(
                text: _syncBusy ? 'Syncing...' : 'Backup Now',
                fontSize: ResponsiveUtils.fontSize(context, 10.5),
                fontWeight: FontWeight.bold,
                color: AppColors.textOnParchment,
              ),
            ),
            SizedBox(width: ResponsiveUtils.width(context, 6)),
            AppPaintedButton(
              height: ResponsiveUtils.height(context, 34),
              width: ResponsiveUtils.width(context, 102),
              onPressed: _syncBusy ? null : _runRestore,
              child: AppText(
                text: 'Restore',
                fontSize: ResponsiveUtils.fontSize(context, 10.5),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SizedBox(height: ResponsiveUtils.height(context, 6)),
        // Filter + Search bar
        Row(
          children: [
            SizedBox(
              width: ResponsiveUtils.width(context, 190),
              child: TextField(
                controller: _logSearchController,
                onChanged: (_) => setState(() {}),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: ResponsiveUtils.fontSize(context, 11),
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search sync/activity logs...',
                  hintStyle: const TextStyle(color: Colors.white54, fontSize: 11),
                  prefixIcon: const Icon(Icons.search, size: 16, color: Colors.white70),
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
                      ('auth', 'Auth'),
                      ('battle', 'Battle'),
                      ('shop', 'Shop'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            pair.$2,
                            style: const TextStyle(fontSize: 10.5),
                          ),
                          selected: _logFilter == pair.$1,
                          selectedColor: AppColors.accentGold,
                          backgroundColor: Colors.black38,
                          labelStyle: TextStyle(
                            color: _logFilter == pair.$1
                                ? AppColors.textOnParchment
                                : Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) =>
                              setState(() => _logFilter = pair.$1),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: ResponsiveUtils.height(context, 6)),
        Expanded(
          child: filteredLogs.isEmpty
              ? Center(
                  child: AppText(
                    text: 'No sync or activity logs match your filter.',
                    fontSize: ResponsiveUtils.fontSize(context, 11.5),
                    color: Colors.white60,
                  ),
                )
              : ListView.separated(
                  itemCount: filteredLogs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 5),
                  itemBuilder: (context, index) =>
                      _buildLogRow(context, filteredLogs[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildReportsTab(BuildContext context) {
    final q = _reportSearchController.text.trim().toLowerCase();
    final reports = _state.battleReports.where((r) {
      if (_reportOutcomeFilter != null && r.isVictory != _reportOutcomeFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay = '${r.mapName} ${r.topicLabel} ${r.heroId}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    final totalWins = _state.battleReports.where((r) => r.isVictory).length;
    final totalCorrect =
        _state.battleReports.fold<int>(0, (s, r) => s + r.correctAnswers);
    final totalWrong =
        _state.battleReports.fold<int>(0, (s, r) => s + r.wrongAnswers);
    final accuracy = (totalCorrect + totalWrong) == 0
        ? 0
        : ((totalCorrect * 100) / (totalCorrect + totalWrong)).round();

    return Column(
      children: [
        // Summary strip
        Row(
          children: [
            _miniInfoPill(
              context,
              'Recorded Runs',
              '${_state.battleReports.length}',
            ),
            const SizedBox(width: 6),
            _miniInfoPill(context, 'Victories', '$totalWins'),
            const SizedBox(width: 6),
            _miniInfoPill(context, 'Word Accuracy', '$accuracy%'),
            const Spacer(),
            if (_state.battleReports.isNotEmpty)
              TextButton.icon(
                onPressed: _state.clearBattleReports,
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
                controller: _reportSearchController,
                onChanged: (_) => setState(() {}),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: ResponsiveUtils.fontSize(context, 11),
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Filter by arena or topic...',
                  hintStyle: const TextStyle(color: Colors.white54, fontSize: 11),
                  prefixIcon: const Icon(Icons.search, size: 16, color: Colors.white70),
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
              selected: _reportOutcomeFilter == null,
              selectedColor: AppColors.accentGold,
              backgroundColor: Colors.black38,
              labelStyle: TextStyle(
                color: _reportOutcomeFilter == null
                    ? AppColors.textOnParchment
                    : Colors.white70,
                fontWeight: FontWeight.bold,
              ),
              onSelected: (_) => setState(() => _reportOutcomeFilter = null),
            ),
            const SizedBox(width: 4),
            ChoiceChip(
              label: const Text('Victories', style: TextStyle(fontSize: 10.5)),
              selected: _reportOutcomeFilter == true,
              selectedColor: AppColors.success,
              backgroundColor: Colors.black38,
              labelStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              onSelected: (_) => setState(() => _reportOutcomeFilter = true),
            ),
            const SizedBox(width: 4),
            ChoiceChip(
              label: const Text('Defeats', style: TextStyle(fontSize: 10.5)),
              selected: _reportOutcomeFilter == false,
              selectedColor: AppColors.error,
              backgroundColor: Colors.black38,
              labelStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              onSelected: (_) => setState(() => _reportOutcomeFilter = false),
            ),
          ],
        ),
        SizedBox(height: ResponsiveUtils.height(context, 6)),
        Expanded(
          child: reports.isEmpty
              ? Center(
                  child: AppText(
                    text: 'Play a battle stage to record detailed reports here!',
                    fontSize: ResponsiveUtils.fontSize(context, 11.5),
                    color: Colors.white60,
                  ),
                )
              : ListView.separated(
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
                          color: r.isVictory
                              ? AppColors.success.withValues(alpha: 0.5)
                              : AppColors.error.withValues(alpha: 0.5),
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
                                  fontSize:
                                      ResponsiveUtils.fontSize(context, 11),
                                  fontWeight: FontWeight.bold,
                                ),
                                AppText(
                                  text:
                                      '${r.monstersDefeated}/${r.totalMonsters} monsters • ${r.correctAnswers}✓ / ${r.wrongAnswers}✗ • +${r.coinsEarned}c +${r.gemsEarned}g • ${_formatDateTime(r.createdAt)}',
                                  fontSize:
                                      ResponsiveUtils.fontSize(context, 9.5),
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                          ),
                          if (r.id != null)
                            IconButton(
                              onPressed: () =>
                                  _state.deleteBattleReport(r.id!),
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
        ),
      ],
    );
  }

  Widget _buildSecurityTab(BuildContext context) {
    final notifications = _state.activityLogs.take(20).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left: Notifications & Session Lock Status
        Expanded(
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
              Expanded(
                child: notifications.isEmpty
                    ? Center(
                        child: AppText(
                          text: 'No alerts yet.',
                          fontSize: ResponsiveUtils.fontSize(context, 11),
                          color: Colors.white60,
                        ),
                      )
                    : ListView.separated(
                        itemCount: notifications.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 4),
                        itemBuilder: (context, index) =>
                            _buildLogRow(context, notifications[index]),
                      ),
              ),
            ],
          ),
        ),
        SizedBox(width: ResponsiveUtils.width(context, 10)),
        // Right: Active Device Guard & Security Incident Reporting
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
                    text:
                        'Device Code: ${(_state.deviceId ?? "local").substring(0, (_state.deviceId ?? "local").length > 8 ? 8 : (_state.deviceId ?? "local").length)}...',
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
                    initialValue: _securityCategory,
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
                      if (v != null) setState(() => _securityCategory = v);
                    },
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _securityDescController,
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
                    onPressed: () async {
                      final res = await _state.submitSecurityReport(
                        category: _securityCategory,
                        description: _securityDescController.text,
                      );
                      if (!mounted) return;
                      if (res.success) {
                        _securityDescController.clear();
                      }
                      _setBanner(res.message, isError: !res.success);
                    },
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
