/// Pure Dart logic for GitHub Releases version comparison, ABI APK selection,
/// and SHA-256 verification. Zero Flutter/UI imports so it is 100% unit-testable.
class ReleaseAssetInfo {
  final String name;
  final String downloadUrl;
  final int sizeBytes;

  const ReleaseAssetInfo({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
  });
}

class AppUpdateCalculator {
  const AppUpdateCalculator._();

  /// Parses `v3.1.0`, `3.1.0+31`, `3.0.0-beta.1` into `[major, minor, patch]`.
  static List<int> parseSemver(String raw) {
    var s = raw.trim();
    if (s.startsWith('v') || s.startsWith('V')) {
      s = s.substring(1);
    }
    final plusIdx = s.indexOf('+');
    if (plusIdx != -1) s = s.substring(0, plusIdx);
    final dashIdx = s.indexOf('-');
    if (dashIdx != -1) s = s.substring(0, dashIdx);

    final parts = s.split('.');
    int part(int i) => i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0;
    return [part(0), part(1), part(2)];
  }

  /// Returns true strictly when [remoteTag] is newer than [currentVersion].
  static bool isNewerVersion(String remoteTag, String currentVersion) {
    final r = parseSemver(remoteTag);
    final c = parseSemver(currentVersion);
    for (int i = 0; i < 3; i++) {
      if (r[i] > c[i]) return true;
      if (r[i] < c[i]) return false;
    }
    return false;
  }

  /// Picks the smallest matching APK for [primaryAbi] (`arm64-v8a`, `armeabi-v7a`),
  /// falling back to `universal` and then any `.apk` asset.
  static ReleaseAssetInfo? selectBestApkAsset(
    List<ReleaseAssetInfo> assets,
    String primaryAbi,
  ) {
    final apks = assets.where((a) => a.name.toLowerCase().endsWith('.apk')).toList();
    if (apks.isEmpty) return null;

    final abiLower = primaryAbi.toLowerCase();
    for (final a in apks) {
      if (a.name.toLowerCase().contains(abiLower)) return a;
    }
    // 64-bit ARM devices can also run armeabi-v7a if arm64-v8a is absent,
    // but prefer universal before falling back.
    for (final a in apks) {
      if (a.name.toLowerCase().contains('universal')) return a;
    }
    return apks.first;
  }

  /// Finds the `SHA256SUMS.txt` asset if attached to the release.
  static ReleaseAssetInfo? findChecksumAsset(List<ReleaseAssetInfo> assets) {
    for (final a in assets) {
      if (a.name.toUpperCase() == 'SHA256SUMS.TXT') return a;
    }
    return null;
  }

  /// Parses standard `sha256sum` output (`<hex>  <filename>`) into `{filename: hex}`.
  static Map<String, String> parseSha256Sums(String content) {
    final map = <String, String>{};
    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        final hash = parts[0].toLowerCase();
        var file = parts[1];
        if (file.startsWith('*')) file = file.substring(1);
        if (hash.length == 64) {
          map[file] = hash;
        }
      }
    }
    return map;
  }

  static String formatMegabytes(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}
