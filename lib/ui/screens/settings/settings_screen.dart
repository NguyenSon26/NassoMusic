import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/library_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../services/app_update_service.dart';
import '../../widgets/app_update_dialog.dart';
import '../../widgets/history_cleanup_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppVersionInfo? _versionInfo;
  bool _isCheckingUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SettingsProvider>().refreshCacheSize();
      }
    });
  }

  Future<void> _loadVersion() async {
    final v = await AppUpdateService().getInstalledVersion();
    if (mounted) {
      setState(() => _versionInfo = v);
    }
  }

  Future<void> _handleCheckUpdate(BuildContext context) async {
    if (_isCheckingUpdate) return;
    setState(() => _isCheckingUpdate = true);

    final result = await AppUpdateService().checkForUpdate();
    if (!context.mounted) return;
    setState(() => _isCheckingUpdate = false);

    if (result.status == UpdateCheckStatus.updateAvailable && result.latestRelease != null) {
      await AppUpdateDialog.show(
        context,
        currentVersion: result.currentVersion,
        release: result.latestRelease!,
      );
      return;
    }

    final msg = switch (result.status) {
      UpdateCheckStatus.upToDate =>
        'Bạn đang dùng phiên bản mới nhất (${result.currentVersion.display})',
      UpdateCheckStatus.noReleasePublished =>
        'Hiện đang dùng bản ${result.currentVersion.display} (chưa có bản mới hơn trên GitHub)',
      UpdateCheckStatus.offlineOrError =>
        result.message ?? 'Không thể kiểm tra cập nhật lúc này',
      UpdateCheckStatus.updateAvailable => '',
    };

    if (msg.isNotEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _handleClearCache(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final freedBytes = await settings.clearCache();
    if (!context.mounted) return;

    final freedText = _formatBytes(freedBytes);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          freedBytes > 0
              ? 'Đã dọn sạch $freedText bộ nhớ tạm (Cache)'
              : 'Bộ nhớ tạm đã được dọn sạch',
        ),
        backgroundColor: AppColors.surfaceElevated,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final library = context.watch<LibraryProvider>();
    final downloads = context.watch<DownloadProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Cài đặt',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        physics: const BouncingScrollPhysics(),
        children: [
          // Section 1: Playback & Video
          _buildSectionTitle('PHÁT NHẠC & VIDEO'),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.8),
            ),
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.brightCyan,
              inactiveThumbColor: Colors.white70,
              inactiveTrackColor: AppColors.surfaceLight,
              secondary: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: settings.videoModeEnabled ? AppGradients.primary : null,
                  color: settings.videoModeEnabled ? null : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.ondemand_video_rounded,
                  color: settings.videoModeEnabled ? Colors.white : AppColors.textSecondary,
                ),
              ),
              title: const Text(
                'Bật xem video (MV)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Phát video MV đồng bộ trong trình phát thay cho ảnh bìa tĩnh khi có mạng',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              value: settings.videoModeEnabled,
              onChanged: (val) => settings.setVideoModeEnabled(val),
            ),
          ),

          const SizedBox(height: 24),

          // Section 2: Storage & Temporary Cache
          _buildSectionTitle('BỘ NHỚ TẠM & DỮ LIỆU'),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.8),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.brightCyan.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.cleaning_services_rounded,
                          color: AppColors.brightCyan,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Xóa cache bộ nhớ tạm',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              settings.isCalculatingCache
                                  ? 'Đang tính toán dung lượng...'
                                  : 'Đang chiếm: ${settings.formattedCacheSize} (Ảnh bìa, lời & tệp tạm)',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brightCyan.withValues(alpha: 0.18),
                          foregroundColor: AppColors.brightCyan,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: AppColors.brightCyan.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        onPressed: settings.isClearingCache
                            ? null
                            : () => _handleClearCache(context),
                        child: settings.isClearingCache
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.brightCyan,
                                ),
                              )
                            : const Text(
                                'Xóa cache',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white10, height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.accentPurple.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.history_rounded, color: AppColors.accentPurple),
                  ),
                  title: const Text(
                    'Dọn dẹp lịch sử nghe nhạc',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${library.historySongs.length} bài hát đã ghi nhớ',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                  onTap: library.historySongs.isEmpty
                      ? null
                      : () => HistoryCleanupSheet.show(context),
                ),
                const Divider(color: Colors.white10, height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.download_done_rounded, color: AppColors.primaryBlue),
                  ),
                  title: const Text(
                    'Nhạc ngoại tuyến đã tải',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${downloads.downloadedSongs.length} bài hát được giữ nguyên khi xóa cache',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Section 3: App Info & In-App Update
          _buildSectionTitle('THÔNG TIN & CẬP NHẬT'),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.8),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Image.asset(
                        AppConstants.logoAsset,
                        width: 44,
                        height: 44,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${AppConstants.appName} ${_versionInfo?.display ?? 'v1.0.0'}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              AppConstants.appTagline,
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white10, height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.brightCyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.system_update_rounded, color: AppColors.brightCyan),
                  ),
                  title: const Text(
                    'Kiểm tra bản cập nhật mới',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Tải và cập nhật trực tiếp từ GitHub Releases, không mất dữ liệu',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  trailing: _isCheckingUpdate
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.brightCyan,
                          ),
                        )
                      : const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                  onTap: _isCheckingUpdate ? null : () => _handleCheckUpdate(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.0,
      ),
    );
  }
}
