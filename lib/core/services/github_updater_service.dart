import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/calculators/app_update_calculator.dart';

class DeviceAppInfo {
  final String versionName;
  final int versionCode;
  final String primaryAbi;
  final List<String> supportedAbis;

  const DeviceAppInfo({
    required this.versionName,
    required this.versionCode,
    required this.primaryAbi,
    this.supportedAbis = const [],
  });
}

class PendingApkUpdate {
  final String tag;
  final String apkName;
  final String filePath;
  final int sizeBytes;

  const PendingApkUpdate({
    required this.tag,
    required this.apkName,
    required this.filePath,
    required this.sizeBytes,
  });

  Map<String, dynamic> toJson() => {
        'tag': tag,
        'apkName': apkName,
        'filePath': filePath,
        'sizeBytes': sizeBytes,
      };

  static PendingApkUpdate? fromJson(Map<String, dynamic> map) {
    final tag = (map['tag'] as String?) ?? '';
    final apkName = (map['apkName'] as String?) ?? '';
    final filePath = (map['filePath'] as String?) ?? '';
    final sizeBytes = (map['sizeBytes'] as num?)?.toInt() ?? 0;
    if (tag.isEmpty || filePath.isEmpty) return null;
    return PendingApkUpdate(
      tag: tag,
      apkName: apkName,
      filePath: filePath,
      sizeBytes: sizeBytes,
    );
  }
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
/// (`AshenNethsara/Endriam`). Checks install permission BEFORE downloading,
/// picks the exact split-ABI APK (`arm64-v8a` on 64-bit, `armeabi-v7a` on 32-bit),
/// verifies ZIP integrity + SHA-256, and cleans up leftover APKs after install.
class GitHubUpdaterService {
  static const String repoOwner = 'AshenNethsara';
  static const String repoName = 'Endriam';
  static const String latestReleaseUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';
  static const MethodChannel _channel = MethodChannel('com.endriam.app/updater');
  static const String _pendingPrefKey = 'endriam_pending_apk_update_v1';

  const GitHubUpdaterService();

  /// Matches current (`endriam_update_<tag>.apk`) and legacy (`endriam_update.apk`)
  /// updater APK files in app cache.
  static bool isManagedUpdaterApkName(String fileName) {
    final lower = fileName.toLowerCase();
    return lower.startsWith('endriam_update') &&
        (lower.endsWith('.apk') || lower.endsWith('.apk.part'));
  }

  Future<DeviceAppInfo> getDeviceAppInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getAppVersionAndAbi');
      if (res != null) {
        final rawSupported = (res['supportedAbis'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];
        final raw64 = (res['supported64BitAbis'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];
        final combinedAbis = <String>[...raw64, ...rawSupported];
        final rawPrimary = (res['primaryAbi'] as String?) ??
            (combinedAbis.isNotEmpty ? combinedAbis.first : 'armeabi-v7a');
        final normalizedPrimary = AppUpdateCalculator.normalizeAbi(rawPrimary);
        return DeviceAppInfo(
          versionName: (res['versionName'] as String?) ?? '3.5.0',
          versionCode: (res['versionCode'] as num?)?.toInt() ?? 40,
          primaryAbi: normalizedPrimary,
          supportedAbis: combinedAbis,
        );
      }
    } catch (_) {}
    return const DeviceAppInfo(
      versionName: '3.5.0',
      versionCode: 40,
      primaryAbi: 'arm64-v8a',
      supportedAbis: ['arm64-v8a', 'armeabi-v7a'],
    );
  }

  Future<bool> canInstallPackages() async {
    try {
      final res = await _channel.invokeMethod<bool>('canInstallPackages');
      return res ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod<bool>('openInstallPermissionSettings');
    } catch (_) {}
  }

  /// Verifies that [file] begins with the ZIP/APK local file header `PK\x03\x04`.
  static Future<bool> hasValidApkHeader(File file) async {
    try {
      final raf = await file.open();
      try {
        final header = await raf.read(4);
        return header.length == 4 &&
            header[0] == 0x50 &&
            header[1] == 0x4B &&
            header[2] == 0x03 &&
            header[3] == 0x04;
      } finally {
        await raf.close();
      }
    } catch (_) {
      return false;
    }
  }

  /// Returns an already-downloaded, SHA-256-verified APK still on disk if it is
  /// newer than [currentVersion] (and optionally matches [expectedApkName]).
  Future<PendingApkUpdate?> loadPendingVerifiedApk(
    String currentVersion, {
    String? expectedApkName,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_pendingPrefKey);
      if (raw == null || raw.isEmpty) return null;
      final pending = PendingApkUpdate.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (pending == null) {
        await prefs.remove(_pendingPrefKey);
        return null;
      }
      final file = File(pending.filePath);
      final isStillNewer = AppUpdateCalculator.isNewerVersion(pending.tag, currentVersion);
      final abiMismatch = expectedApkName != null &&
          expectedApkName.isNotEmpty &&
          pending.apkName != expectedApkName;
      if (!isStillNewer || abiMismatch || !await file.exists()) {
        if (await file.exists()) {
          await file.delete().catchError((_) => file);
        }
        await prefs.remove(_pendingPrefKey);
        return null;
      }
      final len = await file.length();
      if (pending.sizeBytes > 0 && len != pending.sizeBytes) {
        await file.delete().catchError((_) => file);
        await prefs.remove(_pendingPrefKey);
        return null;
      }
      return pending;
    } catch (_) {
      return null;
    }
  }

  /// Sweeps app cache for leftover `endriam_update*.apk` files (including `.part`
  /// and legacy `endriam_update.apk`) and deletes them to free storage.
  Future<int> cleanupLeftoverApks({
    Directory? cacheDirOverride,
    String? currentVersionOverride,
    bool keepPendingNewer = true,
  }) async {
    int deletedCount = 0;
    try {
      final currentVersion = currentVersionOverride ?? (await getDeviceAppInfo()).versionName;
      final cacheDir = cacheDirOverride ?? await getTemporaryDirectory();

      String? keepAbsolutePath;
      if (keepPendingNewer) {
        final pending = await loadPendingVerifiedApk(currentVersion);
        if (pending != null) {
          keepAbsolutePath = File(pending.filePath).absolute.path;
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_pendingPrefKey);
      }

      if (await cacheDir.exists()) {
        await for (final entity in cacheDir.list(followLinks: false)) {
          if (entity is! File) continue;
          final base = p.basename(entity.path);
          if (!isManagedUpdaterApkName(base)) continue;
          if (keepAbsolutePath != null && entity.absolute.path == keepAbsolutePath) {
            continue;
          }
          try {
            await entity.delete();
            deletedCount++;
          } catch (_) {}
        }
      }
    } catch (_) {}
    return deletedCount;
  }

  Future<void> _savePendingVerifiedApk(PendingApkUpdate pending) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingPrefKey, jsonEncode(pending.toJson()));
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

      final bestApk = AppUpdateCalculator.selectBestApkAsset(
        assets,
        info.primaryAbi,
        supportedAbis: info.supportedAbis,
      );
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

  /// Downloads [apkAsset] chunk-by-chunk to a `.part` file with periodic flushing
  /// (prevents RAM spikes on 2GB devices), validates ZIP magic bytes + SHA-256,
  /// atomically renames to `.apk`, and caches metadata for restart resilience.
  Future<String> downloadAndVerifyApk({
    required String releaseTag,
    required ReleaseAssetInfo apkAsset,
    ReleaseAssetInfo? checksumAsset,
    required void Function(double progress, String statusText) onProgress,
  }) async {
    final cacheDir = await getTemporaryDirectory();
    final safeTag = releaseTag.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final safeAbi = apkAsset.name.toLowerCase().contains('arm64')
        ? 'arm64'
        : (apkAsset.name.toLowerCase().contains('armeabi') ? 'armv7' : 'univ');
    final outFile = File('${cacheDir.path}/endriam_update_${safeTag}_$safeAbi.apk');
    final partFile = File('${outFile.path}.part');

    // Reuse already-verified file on disk ONLY if tag AND exact apkName match
    final info = await getDeviceAppInfo();
    final existing = await loadPendingVerifiedApk(
      info.versionName,
      expectedApkName: apkAsset.name,
    );
    if (existing != null &&
        existing.tag == releaseTag &&
        existing.apkName == apkAsset.name &&
        await File(existing.filePath).exists()) {
      onProgress(1.0, 'Already downloaded and verified. Opening installer...');
      return existing.filePath;
    }

    // Clear any older or mismatched-ABI APKs before streaming the new one
    await cleanupLeftoverApks(
      cacheDirOverride: cacheDir,
      currentVersionOverride: info.versionName,
      keepPendingNewer: false,
    );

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
      int sinceFlush = 0;
      final sink = partFile.openWrite();
      try {
        await for (final chunk in resp) {
          sink.add(chunk);
          received += chunk.length;
          sinceFlush += chunk.length;
          // Flush every 512 KB to avoid heap buffering / OOM on low-RAM phones
          if (sinceFlush >= 512 * 1024) {
            await sink.flush();
            sinceFlush = 0;
          }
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

      if (!await hasValidApkHeader(partFile)) {
        await partFile.delete().catchError((_) => partFile);
        throw const FormatException('Downloaded file is not a valid Android APK.');
      }

      if (checksumAsset != null) {
        onProgress(0.99, 'Verifying SHA-256 checksum...');
        final sumReq = await client.getUrl(Uri.parse(checksumAsset.downloadUrl));
        sumReq.headers.set(HttpHeaders.userAgentHeader, 'Endriam-Android-Updater');
        final sumResp = await sumReq.close().timeout(const Duration(seconds: 15));
        if (sumResp.statusCode != 200) {
          await partFile.delete().catchError((_) => partFile);
          throw HttpException('Could not fetch SHA256SUMS.txt (HTTP ${sumResp.statusCode}).');
        }
        final sumText = await utf8.decoder.bind(sumResp).join();
        final sums = AppUpdateCalculator.parseSha256Sums(sumText);
        final expected = sums[apkAsset.name];
        if (expected == null) {
          await partFile.delete().catchError((_) => partFile);
          throw FormatException('Checksum entry missing for ${apkAsset.name}.');
        }
        final actualDigest = await sha256.bind(partFile.openRead()).first;
        if (actualDigest.toString().toLowerCase() != expected) {
          await partFile.delete().catchError((_) => partFile);
          throw const FormatException('SHA-256 checksum mismatch. Download aborted for safety.');
        }
      }

      if (await outFile.exists()) {
        await outFile.delete().catchError((_) => outFile);
      }
      await partFile.rename(outFile.path);

      final finalLen = await outFile.length();
      await _savePendingVerifiedApk(
        PendingApkUpdate(
          tag: releaseTag,
          apkName: apkAsset.name,
          filePath: outFile.path,
          sizeBytes: finalLen,
        ),
      );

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
