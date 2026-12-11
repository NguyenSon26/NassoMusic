import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../services/app_update_service.dart';

class AppUpdateDialog extends StatefulWidget {
  final AppVersionInfo currentVersion;
  final AppReleaseInfo release;

  const AppUpdateDialog({
    super.key,
    required this.currentVersion,
    required this.release,
  });

  static Future<void> show(
    BuildContext context, {
    required AppVersionInfo currentVersion,
    required AppReleaseInfo release,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AppUpdateDialog(
        currentVersion: currentVersion,
        release: release,
      ),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isDownloading = false;
  bool _cancelled = false;
  double _progress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _statusMessage;
  String? _downloadedApkPath;

  String _formatMb(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _startUpdate() async {
    setState(() {
      _isDownloading = true;
      _cancelled = false;
      _progress = 0.0;
      _statusMessage = 'Đang kết nối máy chủ GitHub...';
    });

    try {
      final path = await AppUpdateService().downloadUpdateApk(
        widget.release,
        onProgress: (ratio, received, total) {
          if (mounted) {
            setState(() {
              _progress = ratio;
              _receivedBytes = received;
              _totalBytes = total;
              _statusMessage = 'Đang tải bản cập nhật...';
            });
          }
        },
        isCancelled: () => _cancelled,
      );

      if (!mounted) return;
      setState(() {
        _downloadedApkPath = path;
        _statusMessage = 'Đang mở trình cài đặt Android...';
      });

      final installStatus = await AppUpdateService().installApk(path);
      if (!mounted) return;

      if (installStatus == 'permission_requested') {
        setState(() {
          _isDownloading = false;
          _statusMessage =
              'Vui lòng bật "Cho phép từ nguồn này" trong Cài đặt, hệ thống sẽ tự mở cài đặt đè ngay khi quay lại.';
        });
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _retryInstallExisting() async {
    if (_downloadedApkPath == null) {
      await _startUpdate();
      return;
    }
    try {
      final status = await AppUpdateService().installApk(_downloadedApkPath!);
      if (mounted && status != 'permission_requested') {
        Navigator.pop(context);
      }
    } catch (_) {
      await _startUpdate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.brightCyan.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.system_update_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Có bản cập nhật mới',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'v${widget.currentVersion.versionName}  →  v${widget.release.cleanVersion}'
                        '${widget.release.formattedSize.isNotEmpty ? ' • ${widget.release.formattedSize}' : ''}',
                        style: const TextStyle(
                          color: AppColors.brightCyan,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 160),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: SingleChildScrollView(
                child: Text(
                  widget.release.releaseNotes,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),
            const Text(
              'Cập nhật trực tiếp giữ nguyên nhạc ngoại tuyến, playlist và lịch sử nghe.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
            ),

            if (_isDownloading || _statusMessage != null) ...[
              const SizedBox(height: 14),
              if (_isDownloading) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _progress > 0 ? _progress : null,
                    minHeight: 6,
                    backgroundColor: Colors.white10,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.brightCyan),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                _isDownloading && _totalBytes > 0
                    ? '${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)} (${(_progress * 100).toInt()}%)'
                    : (_statusMessage ?? ''),
                style: TextStyle(
                  color: _isDownloading ? AppColors.brightCyan : Colors.orangeAccent,
                  fontSize: 12,
                ),
              ),
            ],

            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    if (_isDownloading) {
                      _cancelled = true;
                    }
                    Navigator.pop(context);
                  },
                  child: Text(
                    _isDownloading ? 'Hủy tải' : 'Để sau',
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isDownloading
                      ? null
                      : (_downloadedApkPath != null ? _retryInstallExisting : _startUpdate),
                  child: Text(
                    _isDownloading
                        ? 'Đang tải...'
                        : (_downloadedApkPath != null ? 'Cài đặt ngay' : 'Cập nhật ngay'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
