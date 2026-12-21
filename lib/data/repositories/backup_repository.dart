import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../db/app_database.dart';

/// Serializes and restores all non-secret user preferences from SharedPreferences
/// so JSON Backup/Restore, Google Drive Sync, and GitHub Gist Sync preserve
/// theme, typography, heatmap style, badge style, toggles, and bookmarked quotes.
class SettingsBackupCodec {
  const SettingsBackupCodec._();

  static const List<String> intKeys = [
    'themePreset',
    'homeLayout',
    'rankVibe',
    'badgeStyle',
    'rewardMode',
    'shopMode',
    'missedRule',
    'planStructure',
    'heatmapStyle',
    'quotePersist',
  ];

  static const List<String> doubleKeys = [
    'englishFontScale',
    'sinhalaFontScale',
  ];

  static const List<String> boolKeys = [
    'weeklyQuests',
    'redTaskEnabled',
    'restMode',
    'showHeatmap',
    'showQuotes',
    'sinhalaQuotes',
    'sparkSinhala',
    'soundEnabled',
    'hapticsEnabled',
    'habitNotif',
  ];

  static const List<String> stringKeys = [
    'enabledDrills',
  ];

  static const String bookmarksKey = 'bookmarked_master_quotes';

  static Future<Map<String, dynamic>> exportPreferences() async {
    final p = await SharedPreferences.getInstance();
    final map = <String, dynamic>{};
    for (final k in intKeys) {
      final v = p.getInt(k);
      if (v != null) map[k] = v;
    }
    for (final k in doubleKeys) {
      final v = p.getDouble(k);
      if (v != null) map[k] = v;
    }
    for (final k in boolKeys) {
      final v = p.getBool(k);
      if (v != null) map[k] = v;
    }
    for (final k in stringKeys) {
      final v = p.getString(k);
      if (v != null) map[k] = v;
    }
    final bookmarks = p.getStringList(bookmarksKey);
    if (bookmarks != null) {
      map[bookmarksKey] = bookmarks;
    }
    return map;
  }

  static Future<void> restorePreferences(
    Map<String, dynamic>? settingsMap, {
    RestoreMode mode = RestoreMode.replace,
  }) async {
    if (settingsMap == null || settingsMap.isEmpty) return;
    final p = await SharedPreferences.getInstance();

    if (mode == RestoreMode.replace) {
      for (final k in [...intKeys, ...doubleKeys, ...boolKeys, ...stringKeys]) {
        if (!settingsMap.containsKey(k)) {
          await p.remove(k);
        }
      }
    }

    for (final k in intKeys) {
      final v = settingsMap[k];
      if (v is num) await p.setInt(k, v.toInt());
    }
    for (final k in doubleKeys) {
      final v = settingsMap[k];
      if (v is num) await p.setDouble(k, v.toDouble());
    }
    for (final k in boolKeys) {
      final v = settingsMap[k];
      if (v is bool) await p.setBool(k, v);
    }
    for (final k in stringKeys) {
      final v = settingsMap[k];
      if (v is String) await p.setString(k, v);
    }

    final rawBookmarks = settingsMap[bookmarksKey];
    if (rawBookmarks is List) {
      final incoming = rawBookmarks.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
      if (mode == RestoreMode.merge) {
        final existing = p.getStringList(bookmarksKey) ?? const <String>[];
        final merged = <String>{...existing, ...incoming}.toList();
        await p.setStringList(bookmarksKey, merged);
      } else {
        await p.setStringList(bookmarksKey, incoming);
      }
    }
  }
}

/// Decoupled BackupRepository interface so optional Google Drive sync
/// can be plugged in later without touching UI or database logic.
abstract class BackupRepository {
  Future<Map<String, dynamic>> exportFullSnapshot();
  Future<void> restoreFullSnapshot(Map<String, dynamic> decoded, {RestoreMode mode = RestoreMode.replace});
  Future<String> exportBackup();
  Future<bool> importBackup({RestoreMode mode = RestoreMode.replace});
}

class LocalJsonBackupRepository implements BackupRepository {
  final AppDatabase _db;
  LocalJsonBackupRepository(this._db);

  @override
  Future<Map<String, dynamic>> exportFullSnapshot() async {
    final snapshot = await _db.exportSnapshot();
    snapshot['backup_format_version'] = 4;
    snapshot['app_settings'] = await SettingsBackupCodec.exportPreferences();
    return snapshot;
  }

  @override
  Future<void> restoreFullSnapshot(
    Map<String, dynamic> decoded, {
    RestoreMode mode = RestoreMode.replace,
  }) async {
    await _db.restoreSnapshot(decoded, mode: mode);
    final rawSettings = decoded['app_settings'];
    if (rawSettings is Map) {
      await SettingsBackupCodec.restorePreferences(
        Map<String, dynamic>.from(rawSettings),
        mode: mode,
      );
    }
  }

  @override
  Future<String> exportBackup() async {
    final snapshot = await exportFullSnapshot();
    final jsonStr = const JsonEncoder.withIndent('  ').convert(snapshot);
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final file = File('${dir.path}/endriam_backup_$stamp.json');
    await file.writeAsString(jsonStr);
    await Share.shareXFiles([XFile(file.path)], text: 'Endriam Offline Backup ($stamp)');
    return file.path;
  }

  @override
  Future<bool> importBackup({RestoreMode mode = RestoreMode.replace}) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (res == null || res.files.single.path == null) return false;
    final content = await File(res.files.single.path!).readAsString();
    final decoded = jsonDecode(content) as Map<String, dynamic>;
    await restoreFullSnapshot(decoded, mode: mode);
    return true;
  }
}
