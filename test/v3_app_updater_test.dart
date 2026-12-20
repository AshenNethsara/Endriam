import 'dart:convert';
import 'dart:io';
import 'package:endriam/core/services/github_updater_service.dart';
import 'package:endriam/domain/calculators/app_update_calculator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppUpdateCalculator', () {
    test('compares semver tags accurately', () {
      expect(AppUpdateCalculator.isNewerVersion('v3.1.0', '3.0.0'), isTrue);
      expect(AppUpdateCalculator.isNewerVersion('v3.1.0', '3.0.0+30'), isTrue);
      expect(AppUpdateCalculator.isNewerVersion('v3.1.1', '3.1.0'), isTrue);
      expect(AppUpdateCalculator.isNewerVersion('v4.0.0', '3.9.9'), isTrue);
      expect(AppUpdateCalculator.isNewerVersion('v3.1.0', '3.1.0'), isFalse);
      expect(AppUpdateCalculator.isNewerVersion('v3.0.0', '3.1.0'), isFalse);
    });

    test('selects matching ABI APK (armeabi-v7a for 2GB 32-bit, arm64-v8a for 64-bit, universal fallback)', () {
      const assets = [
        ReleaseAssetInfo(name: 'SHA256SUMS.txt', downloadUrl: 'https://example/sums', sizeBytes: 280),
        ReleaseAssetInfo(name: 'endriam-v3.1.0-arm64-v8a.apk', downloadUrl: 'https://example/arm64', sizeBytes: 27000000),
        ReleaseAssetInfo(name: 'endriam-v3.1.0-armeabi-v7a.apk', downloadUrl: 'https://example/v7a', sizeBytes: 25000000),
        ReleaseAssetInfo(name: 'endriam-v3.1.0-universal.apk', downloadUrl: 'https://example/uni', sizeBytes: 64000000),
      ];

      expect(
        AppUpdateCalculator.selectBestApkAsset(assets, 'armeabi-v7a')?.name,
        'endriam-v3.1.0-armeabi-v7a.apk',
      );
      expect(
        AppUpdateCalculator.selectBestApkAsset(assets, 'arm64-v8a')?.name,
        'endriam-v3.1.0-arm64-v8a.apk',
      );
      expect(
        AppUpdateCalculator.selectBestApkAsset(assets, 'x86_64')?.name,
        'endriam-v3.1.0-universal.apk',
      );
      expect(AppUpdateCalculator.findChecksumAsset(assets)?.name, 'SHA256SUMS.txt');
    });

    test('parses SHA256SUMS.txt entries cleanly', () {
      const hashA = 'c3621dad6982031ef9b1e7760a28dea7fd736acc34fe0acefb4c7f86ea15b56a';
      const hashB = 'c75be0e4b0521679699aa510f451f1b019c03487ed4ee5fb3d2d746fc39e328c';
      const raw = '$hashA  endriam-v3.1.0-arm64-v8a.apk\n$hashB *endriam-v3.1.0-armeabi-v7a.apk\n';
      final parsed = AppUpdateCalculator.parseSha256Sums(raw);
      expect(parsed['endriam-v3.1.0-arm64-v8a.apk'], hashA);
      expect(parsed['endriam-v3.1.0-armeabi-v7a.apk'], hashB);
    });
  });

  group('GitHubUpdaterService leftover APK cleanup', () {
    test('deletes installed and legacy updater APKs while ignoring non-updater files', () async {
      final tempDir = await Directory.systemTemp.createTemp('endriam_apk_cleanup_test_');
      try {
        final installedApk = File('${tempDir.path}/endriam_update_v3.2.2.apk')..writeAsBytesSync([1, 2, 3, 4]);
        final legacyApk = File('${tempDir.path}/endriam_update.apk')..writeAsBytesSync([5, 6, 7]);
        final unrelatedFile = File('${tempDir.path}/keep_me.json')..writeAsStringSync('{}');

        SharedPreferences.setMockInitialValues({
          'endriam_pending_apk_update_v1': jsonEncode({
            'tag': 'v3.2.2',
            'apkName': 'endriam-v3.2.2-armeabi-v7a.apk',
            'filePath': installedApk.path,
            'sizeBytes': 4,
          }),
        });

        const service = GitHubUpdaterService();
        final deleted = await service.cleanupLeftoverApks(
          cacheDirOverride: tempDir,
          currentVersionOverride: '3.2.2',
        );

        expect(await installedApk.exists(), isFalse);
        expect(await legacyApk.exists(), isFalse);
        expect(await unrelatedFile.exists(), isTrue);
        // installedApk is deleted by loadPendingVerifiedApk, legacyApk by directory sweep
        expect(deleted, greaterThanOrEqualTo(1));
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('endriam_pending_apk_update_v1'), isNull);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('preserves a still-newer pending verified APK while deleting older leftover APKs', () async {
      final tempDir = await Directory.systemTemp.createTemp('endriam_apk_preserve_test_');
      try {
        final newerApk = File('${tempDir.path}/endriam_update_v3.3.0.apk')..writeAsBytesSync([1, 2, 3, 4, 5]);
        final staleApk = File('${tempDir.path}/endriam_update_v3.2.1.apk')..writeAsBytesSync([9, 9]);

        SharedPreferences.setMockInitialValues({
          'endriam_pending_apk_update_v1': jsonEncode({
            'tag': 'v3.3.0',
            'apkName': 'endriam-v3.3.0-armeabi-v7a.apk',
            'filePath': newerApk.path,
            'sizeBytes': 5,
          }),
        });

        const service = GitHubUpdaterService();
        final deleted = await service.cleanupLeftoverApks(
          cacheDirOverride: tempDir,
          currentVersionOverride: '3.2.2',
        );

        expect(await newerApk.exists(), isTrue);
        expect(await staleApk.exists(), isFalse);
        expect(deleted, 1);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}
