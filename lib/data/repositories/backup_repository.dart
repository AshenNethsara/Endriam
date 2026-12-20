import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../db/app_database.dart';

/// Decoupled BackupRepository interface so optional Google Drive sync
/// can be plugged in later without touching UI or database logic.
abstract class BackupRepository {
  Future<String> exportBackup();
  Future<bool> importBackup({RestoreMode mode = RestoreMode.replace});
}

class LocalJsonBackupRepository implements BackupRepository {
  final AppDatabase _db;
  LocalJsonBackupRepository(this._db);

  @override
  Future<String> exportBackup() async {
    final snapshot = await _db.exportSnapshot();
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
    await _db.restoreSnapshot(decoded, mode: mode);
    return true;
  }
}
