import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../core/constants/app_constants.dart';

class AppVersionInfo {
  final String versionName;
  final int versionCode;

  const AppVersionInfo({
    required this.versionName,
    required this.versionCode,
  });

  String get display => 'v$versionName (Build $versionCode)';
}

class AppReleaseInfo {
  final String tagName;
  final String cleanVersion;
  final int? buildNumber;
  final String releaseNotes;
  final String apkDownloadUrl;
  final int apkSizeBytes;
  final String htmlUrl;

  const AppReleaseInfo({
    required this.tagName,
    required this.cleanVersion,
    this.buildNumber,
    required this.releaseNotes,
    required this.apkDownloadUrl,
    required this.apkSizeBytes,
    required this.htmlUrl,
  });

  String get formattedSize {
    if (apkSizeBytes <= 0) return '';
    return '${(apkSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

enum UpdateCheckStatus {
  updateAvailable,
  upToDate,
  noReleasePublished,
  offlineOrError,
}

class UpdateCheckResult {
  final UpdateCheckStatus status;
  final AppVersionInfo currentVersion;
  final AppReleaseInfo? latestRelease;
  final String? message;

  const UpdateCheckResult({
    required this.status,
    required this.currentVersion,
    this.latestRelease,
    this.message,
  });
}

class AppUpdateService {
  static final AppUpdateService _instance = AppUpdateService._internal();
  factory AppUpdateService() => _instance;
  AppUpdateService._internal();

  static const MethodChannel _channel = MethodChannel('com.nasso.music/app_updater');

  AppVersionInfo? _cachedVersion;
  bool _hasCheckedOnStartup = false;

  Future<AppVersionInfo> getInstalledVersion() async {
    if (_cachedVersion != null) return _cachedVersion!;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (res != null) {
        final name = (res['versionName'] ?? '1.0.0').toString();
        final rawCode = res['versionCode'];
        final code = rawCode is num ? rawCode.toInt() : int.tryParse('$rawCode') ?? 1;
        _cachedVersion = AppVersionInfo(versionName: name, versionCode: code);
        return _cachedVersion!;
      }
    } catch (_) {}
    return const AppVersionInfo(versionName: '1.0.0', versionCode: 1);
  }

  /// Check GitHub Releases (`NguyenSon26/NassoMusic`) for a newer APK release.
  Future<UpdateCheckResult> checkForUpdate({bool isStartupAutoCheck = false}) async {
    if (isStartupAutoCheck) {
      if (_hasCheckedOnStartup) {
        final v = await getInstalledVersion();
        return UpdateCheckResult(status: UpdateCheckStatus.upToDate, currentVersion: v);
      }
      _hasCheckedOnStartup = true;
    }

    final current = await getInstalledVersion();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 7);

    try {
      final uri = Uri.parse(
        'https://api.github.com/repos/${AppConstants.githubOwner}/${AppConstants.githubRepo}/releases/latest',
      );
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 7));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set(HttpHeaders.userAgentHeader, 'NassoMusic/${current.versionName}');

      final res = await req.close().timeout(const Duration(seconds: 7));
      if (res.statusCode == HttpStatus.notFound) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.noReleasePublished,
          currentVersion: current,
          message: 'Chưa có bản phát hành nào trên GitHub Releases.',
        );
      }

      if (res.statusCode != HttpStatus.ok) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.offlineOrError,
          currentVersion: current,
          message: 'Không thể kiểm tra cập nhật (HTTP ${res.statusCode}).',
        );
      }

      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body) as Map<String, dynamic>;

      final tag = (json['tag_name'] ?? '').toString().trim();
      final notes = (json['body'] ?? '').toString().trim();
      final htmlUrl = (json['html_url'] ?? '').toString();
      final assets = json['assets'] as List<dynamic>? ?? const [];

      Map<String, dynamic>? apkAsset;
      for (final asset in assets) {
        if (asset is Map<String, dynamic>) {
          final name = (asset['name'] ?? '').toString().toLowerCase();
          if (name.endsWith('.apk')) {
            apkAsset = asset;
            break;
          }
        }
      }

      if (tag.isEmpty || apkAsset == null) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          currentVersion: current,
        );
      }

      final parsed = _parseTagVersion(tag);
      final releaseInfo = AppReleaseInfo(
        tagName: tag,
        cleanVersion: parsed.semver,
        buildNumber: parsed.build,
        releaseNotes: notes.isNotEmpty ? notes : 'Cải thiện hiệu năng và sửa lỗi.',
        apkDownloadUrl: (apkAsset['browser_download_url'] ?? '').toString(),
        apkSizeBytes: (apkAsset['size'] is num) ? (apkAsset['size'] as num).toInt() : 0,
        htmlUrl: htmlUrl,
      );

      final newer = _isVersionNewer(
        remoteSemver: parsed.semver,
        remoteBuild: parsed.build,
        localSemver: current.versionName,
        localBuild: current.versionCode,
      );

      return UpdateCheckResult(
        status: newer ? UpdateCheckStatus.updateAvailable : UpdateCheckStatus.upToDate,
        currentVersion: current,
        latestRelease: releaseInfo,
      );
    } catch (e) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: current,
        message: 'Không có kết nối mạng hoặc GitHub phản hồi chậm.',
      );
    } finally {
      client.close();
    }
  }

  ({String semver, int? build}) _parseTagVersion(String rawTag) {
    var cleaned = rawTag.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    final parts = cleaned.split('+');
    final semver = parts.first.split('-').first.trim();
    final build = parts.length > 1 ? int.tryParse(parts[1].trim()) : null;
    return (semver: semver, build: build);
  }

  bool _isVersionNewer({
    required String remoteSemver,
    required int? remoteBuild,
    required String localSemver,
    required int localBuild,
  }) {
    final rNums = remoteSemver.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lNums = localSemver.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();

    final maxLen = rNums.length > lNums.length ? rNums.length : lNums.length;
    for (int i = 0; i < maxLen; i++) {
      final r = i < rNums.length ? rNums[i] : 0;
      final l = i < lNums.length ? lNums[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }

    if (remoteBuild != null && remoteBuild > localBuild) {
      return true;
    }
    return false;
  }

  /// Download APK into temporary `update/` folder (which is exposed via FileProvider)
  Future<String> downloadUpdateApk(
    AppReleaseInfo release, {
    required void Function(double progress, int receivedBytes, int totalBytes) onProgress,
    bool Function()? isCancelled,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final updateDir = Directory('${tempDir.path}/update');
    if (!await updateDir.exists()) {
      await updateDir.create(recursive: true);
    }

    // Remove previous update files cleanly
    await for (final entity in updateDir.list(followLinks: false)) {
      try {
        await entity.delete(recursive: true);
      } catch (_) {}
    }

    final targetFile = File('${updateDir.path}/NassoMusic_${release.cleanVersion}.apk');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

    try {
      final req = await client.getUrl(Uri.parse(release.apkDownloadUrl));
      req.followRedirects = true;
      req.maxRedirects = 6;
      req.headers.set(HttpHeaders.userAgentHeader, 'NassoMusic-Updater/1.0');

      final res = await req.close();
      if (res.statusCode != HttpStatus.ok) {
        throw Exception('Lỗi tải bản cập nhật (HTTP ${res.statusCode})');
      }

      final total = res.contentLength > 0 ? res.contentLength : release.apkSizeBytes;
      int received = 0;
      final sink = targetFile.openWrite();

      await for (final chunk in res) {
        if (isCancelled != null && isCancelled()) {
          await sink.close();
          if (await targetFile.exists()) await targetFile.delete();
          throw Exception('Đã hủy tải cập nhật');
        }
        sink.add(chunk);
        received += chunk.length;
        final ratio = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
        onProgress(ratio, received, total);
      }

      await sink.flush();
      await sink.close();

      if (!await targetFile.exists() || await targetFile.length() < 1024 * 1024) {
        throw Exception('File APK tải về không hợp lệ');
      }

      return targetFile.path;
    } finally {
      client.close();
    }
  }

  /// Invoke Android native PackageInstaller via FileProvider.
  /// Returns `'launched'` or `'permission_requested'`.
  Future<String> installApk(String filePath) async {
    final res = await _channel.invokeMethod<String>('installApk', {
      'filePath': filePath,
    });
    return res ?? 'launched';
  }
}
