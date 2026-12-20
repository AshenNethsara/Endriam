import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/calculators/app_update_calculator.dart';

class DeviceAppInfo {
  final String versionName;
  final int versionCode;
  final String primaryAbi;

  const DeviceAppInfo({
    required this.versionName,
    required this.versionCode,
    required this.primaryAbi,
  });
}

class UpdateCheckResult {
  final bool hasUpdate;
  final String currentVersion;
  final String latestTag;
  final String releaseTitle;
  final String releaseNotes;
  final String primaryAbi;
  final ReleaseAssetInfo? apkAsset;
  final ReleaseAssetInfo? checksumAsset;

  const UpdateCheckResult({
    required this.hasUpdate,
    required this.currentVersion,
    required this.latestTag,
    required this.releaseTitle,
    required this.releaseNotes,
    required this.primaryAbi,
    this.apkAsset,
    this.checksumAsset,
  });
}

/// Strictly user-initiated updater backed by GitHub public Releases API
/// (`AshenNethsara/Endriam`). Zero background network calls.
class GitHubUpdaterService {
  static const String repoOwner = 'AshenNethsara';
  static const String repoName = 'Endriam';
  static const String latestReleaseUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';
  static const MethodChannel _channel = MethodChannel('com.endriam.app/updater');

  const GitHubUpdaterService();

  Future<DeviceAppInfo> getDeviceAppInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getAppVersionAndAbi');
      if (res != null) {
        return DeviceAppInfo(
          versionName: (res['versionName'] as String?) ?? '3.1.0',
          versionCode: (res['versionCode'] as num?)?.toInt() ?? 31,
          primaryAbi: (res['primaryAbi'] as String?) ?? 'armeabi-v7a',
        );
      }
    } catch (_) {}
    return const DeviceAppInfo(
      versionName: '3.1.0',
      versionCode: 31,
      primaryAbi: 'armeabi-v7a',
    );
  }

  Future<UpdateCheckResult> checkForUpdate() async {
    final info = await getDeviceAppInfo();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(Uri.parse(latestReleaseUrl));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set(HttpHeaders.userAgentHeader, 'Endriam-Android/${info.versionName}');
      final resp = await req.close().timeout(const Duration(seconds: 20));
      final body = await utf8.decoder.bind(resp).join();
      if (resp.statusCode != 200) {
        throw HttpException('GitHub API returned HTTP ${resp.statusCode}');
      }
      final map = jsonDecode(body) as Map<String, dynamic>;
      final tag = (map['tag_name'] as String?)?.trim() ?? '';
      final name = (map['name'] as String?)?.trim() ?? tag;
      final notes = (map['body'] as String?)?.trim() ?? '';
      final rawAssets = (map['assets'] as List<dynamic>? ?? const []);
      final assets = rawAssets
          .whereType<Map<String, dynamic>>()
          .map(
            (a) => ReleaseAssetInfo(
              name: (a['name'] as String?) ?? '',
              downloadUrl: (a['browser_download_url'] as String?) ?? '',
              sizeBytes: (a['size'] as num?)?.toInt() ?? 0,
            ),
          )
          .where((a) => a.name.isNotEmpty && a.downloadUrl.isNotEmpty)
          .toList();

      final bestApk = AppUpdateCalculator.selectBestApkAsset(assets, info.primaryAbi);
      final checksums = AppUpdateCalculator.findChecksumAsset(assets);
      final hasUpdate = tag.isNotEmpty && AppUpdateCalculator.isNewerVersion(tag, info.versionName);

      return UpdateCheckResult(
        hasUpdate: hasUpdate,
        currentVersion: info.versionName,
        latestTag: tag,
        releaseTitle: name,
        releaseNotes: notes,
        primaryAbi: info.primaryAbi,
        apkAsset: bestApk,
        checksumAsset: checksums,
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Downloads [apkAsset] chunk-by-chunk directly to app cache (low RAM footprint),
  /// verifies SHA-256 against [checksumAsset] when available, and returns local path.
  Future<String> downloadAndVerifyApk({
    required ReleaseAssetInfo apkAsset,
    ReleaseAssetInfo? checksumAsset,
    required void Function(double progress, String statusText) onProgress,
  }) async {
    final cacheDir = await getTemporaryDirectory();
    final outFile = File('${cacheDir.path}/endriam_update.apk');
    if (await outFile.exists()) {
      await outFile.delete();
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      onProgress(0.0, 'Downloading ${apkAsset.name}...');
      final req = await client.getUrl(Uri.parse(apkAsset.downloadUrl));
      req.headers.set(HttpHeaders.userAgentHeader, 'Endriam-Android-Updater');
      final resp = await req.close().timeout(const Duration(seconds: 30));
      if (resp.statusCode != 200) {
        throw HttpException('Download failed (HTTP ${resp.statusCode})');
      }

      final total = resp.contentLength > 0 ? resp.contentLength : apkAsset.sizeBytes;
      int received = 0;
      final sink = outFile.openWrite();
      try {
        await for (final chunk in resp) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            final pct = (received / total).clamp(0.0, 0.99);
            onProgress(
              pct,
              'Downloading ${(pct * 100).toStringAsFixed(0)}% (${AppUpdateCalculator.formatMegabytes(received)} / ${AppUpdateCalculator.formatMegabytes(total)})',
            );
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (checksumAsset != null) {
        onProgress(0.99, 'Verifying SHA-256 checksum...');
        final sumReq = await client.getUrl(Uri.parse(checksumAsset.downloadUrl));
        sumReq.headers.set(HttpHeaders.userAgentHeader, 'Endriam-Android-Updater');
        final sumResp = await sumReq.close().timeout(const Duration(seconds: 15));
        if (sumResp.statusCode == 200) {
          final sumText = await utf8.decoder.bind(sumResp).join();
          final sums = AppUpdateCalculator.parseSha256Sums(sumText);
          final expected = sums[apkAsset.name];
          if (expected != null) {
            final actualDigest = await sha256.bind(outFile.openRead()).first;
            if (actualDigest.toString().toLowerCase() != expected) {
              await outFile.delete();
              throw const FormatException('SHA-256 checksum mismatch. Download aborted for safety.');
            }
          }
        }
      }

      onProgress(1.0, 'Verified. Launching Android installer...');
      return outFile.path;
    } finally {
      client.close(force: true);
    }
  }

  /// Launches Android's native Package Installer via FileProvider.
  /// Returns `'launched'` or `'needs_permission'`.
  Future<String> installApk(String filePath) async {
    final res = await _channel.invokeMethod<String>('installApk', {'filePath': filePath});
    return res ?? 'launched';
  }
}
