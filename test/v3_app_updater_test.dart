import 'package:endriam/domain/calculators/app_update_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
