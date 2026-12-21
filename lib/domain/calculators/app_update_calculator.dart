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

  /// Normalizes OEM / JVM ABI strings (e.g. `aarch64`, `arm64`, `arm64_v8a`)
  /// into canonical Android ABI tokens (`arm64-v8a`, `armeabi-v7a`, `x86_64`).
  static String normalizeAbi(String rawAbi) {
    final lower = rawAbi.trim().toLowerCase().replaceAll('_', '-');
    if (lower.contains('arm64') || lower.contains('aarch64') || lower == 'v8a') {
      return 'arm64-v8a';
    }
    if (lower.contains('armeabi-v7a') || lower.contains('armv7') || lower == 'v7a') {
      return 'armeabi-v7a';
    }
    if (lower.contains('x86-64') || lower.contains('amd64')) {
      return 'x86_64';
    }
    return lower;
  }

  /// Picks the smallest matching split-ABI APK for the device.
  /// Prioritizes `arm64-v8a` on 64-bit devices, then any exact supported ABI,
  /// and only falls back to `universal` if no split-ABI match exists.
  static ReleaseAssetInfo? selectBestApkAsset(
    List<ReleaseAssetInfo> assets,
    String primaryAbi, {
    List<String> supportedAbis = const [],
  }) {
    final apks = assets.where((a) => a.name.toLowerCase().endsWith('.apk')).toList();
    if (apks.isEmpty) return null;

    final candidateAbis = <String>[];
    void addNormalized(String raw) {
      final norm = normalizeAbi(raw);
      if (norm.isNotEmpty && !candidateAbis.contains(norm)) {
        candidateAbis.add(norm);
      }
    }

    // Always prefer 64-bit arm64-v8a first if present anywhere in supportedAbis or primaryAbi
    final allRaw = [primaryAbi, ...supportedAbis];
    for (final raw in allRaw) {
      if (normalizeAbi(raw) == 'arm64-v8a') {
        addNormalized(raw);
      }
    }
    for (final raw in allRaw) {
      addNormalized(raw);
    }

    for (final abi in candidateAbis) {
      for (final a in apks) {
        final nameLower = a.name.toLowerCase().replaceAll('_', '-');
        if (nameLower.contains(abi)) return a;
      }
    }

    // Only fall back to universal if no matching split-ABI APK exists in release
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
