import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../domain/entities/v3_entities.dart';
import '../models/models.dart';
import 'migrations/v4_migration.dart';

/// Offline-first SQLite database. Strictly 0 pre-loaded habits on fresh install.
enum RestoreMode { merge, replace }

class AppDatabase {
  AppDatabase._([this._db]);

  /// Allows injecting an opened [Database] (for `sqflite_common_ffi` unit & migration tests).
  factory AppDatabase.withDatabase(Database db) => AppDatabase._(db);

  static final instance = AppDatabase._();

  static const int currentVersion = V4Migration.targetVersion;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, 'endriam_v1.db');
    _db = await openDatabase(
      path,
      version: currentVersion,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
    return _db!;
  }

  /// Opens a database at an explicit [path] (used by migration tests).
  static Future<AppDatabase> openAtPath(String path) async {
    final db = await openDatabase(
      path,
      version: currentVersion,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
    return AppDatabase._(db);
  }

  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }

  static Future<void> onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE habits(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        scheduled_time TEXT NOT NULL,
        base_xp INTEGER NOT NULL,
        completed_today INTEGER NOT NULL,
        overdue_days INTEGER NOT NULL,
        subtasks TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE daily_completion_logs(
        date_key TEXT PRIMARY KEY,
        ratio REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE goals(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        current_step INTEGER NOT NULL,
        target_step INTEGER NOT NULL,
        unit TEXT NOT NULL,
        milestones TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE todos(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        done INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE slips(
        id TEXT PRIMARY KEY,
        hour_of_day INTEGER NOT NULL,
        trigger_note TEXT NOT NULL,
        timestamp_ms INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE if_then_rules(
        id TEXT PRIMARY KEY,
        if_trigger TEXT NOT NULL,
        then_action TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE drill_records(
        id TEXT PRIMARY KEY,
        drill_type TEXT NOT NULL,
        score REAL NOT NULL,
        label TEXT NOT NULL,
        timestamp_ms INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE shop_items(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        coin_cost INTEGER NOT NULL,
        redeemed INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE user_progress(
        id INTEGER PRIMARY KEY,
        level INTEGER NOT NULL,
        xp INTEGER NOT NULL,
        coins INTEGER NOT NULL,
        streak_days INTEGER NOT NULL,
        hp INTEGER NOT NULL,
        quest_progress INTEGER NOT NULL,
        quest_target INTEGER NOT NULL,
        unlocked_badges TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE hourly_risk(
        hour INTEGER PRIMARY KEY,
        risk INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE rescue_tasks(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        duration TEXT NOT NULL DEFAULT '',
        done_count INTEGER NOT NULL DEFAULT 0,
        created_at_ms INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await V4Migration.createV4Tables(db);

    await db.insert('user_progress', const UserProgress().toMap());
    // Default custom real-life rewards matching HTML v1.4.4
    await db.insert('shop_items', const RewardShopItem(id: 'rw1', title: '1 hr Guilt-Free Gaming', coinCost: 100).toMap());
    await db.insert('shop_items', const RewardShopItem(id: 'rw2', title: 'Watch a Movie / Episode', coinCost: 180).toMap());
    await db.insert('shop_items', const RewardShopItem(id: 'rw3', title: 'Favorite Coffee / Treat', coinCost: 75).toMap());
  }

  static Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute("ALTER TABLE goals ADD COLUMN milestones TEXT NOT NULL DEFAULT ''");
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE shop_items ADD COLUMN redeemed INTEGER NOT NULL DEFAULT 0');
      } catch (_) {}
      await db.execute('''
        CREATE TABLE IF NOT EXISTS hourly_risk(
          hour INTEGER PRIMARY KEY,
          risk INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS rescue_tasks(
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          duration TEXT NOT NULL DEFAULT '',
          done_count INTEGER NOT NULL DEFAULT 0,
          created_at_ms INTEGER NOT NULL DEFAULT 0
        )
      ''');
    }
    if (oldVersion < 4) {
      await V4Migration.migrateFromV3(db);
    }
  }

  // ---------------------------------------------------------------------------
  // Legacy v2.5.0 Tables (Preserved for 100% backward compatibility)
  // ---------------------------------------------------------------------------

  // Habits
  Future<List<HabitItem>> getHabits() async {
    final db = await database;
    final rows = await db.query('habits');
    return rows.map(HabitItem.fromMap).toList();
  }

  Future<void> upsertHabit(HabitItem item) async {
    final db = await database;
    await db.insert('habits', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteHabit(String id) async {
    final db = await database;
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  // Daily completion ratios for 4-Week Heatmap
  Future<Map<String, double>> getDailyLogs() async {
    final db = await database;
    final rows = await db.query('daily_completion_logs');
    return {for (final r in rows) r['date_key'] as String: (r['ratio'] as num).toDouble()};
  }

  Future<void> upsertDailyLog(String dateKey, double ratio) async {
    final db = await database;
    await db.insert(
      'daily_completion_logs',
      {'date_key': dateKey, 'ratio': ratio},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Hourly Risk (0..23 -> 0..10)
  Future<List<int>> getHourlyRisk() async {
    final db = await database;
    final rows = await db.query('hourly_risk');
    final list = List<int>.filled(24, 0);
    for (final r in rows) {
      final h = (r['hour'] as int?) ?? -1;
      if (h >= 0 && h < 24) list[h] = ((r['risk'] as int?) ?? 0).clamp(0, 10);
    }
    return list;
  }

  Future<void> setHourRisk(int hour, int risk) async {
    final db = await database;
    await db.insert(
      'hourly_risk',
      {'hour': hour.clamp(0, 23), 'risk': risk.clamp(0, 10)},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Goals
  Future<List<MilestoneGoal>> getGoals() async {
    final db = await database;
    final rows = await db.query('goals');
    return rows.map(MilestoneGoal.fromMap).toList();
  }

  Future<void> upsertGoal(MilestoneGoal goal) async {
    final db = await database;
    await db.insert('goals', goal.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteGoal(String id) async {
    final db = await database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  // Todos
  Future<List<QuickTodo>> getTodos() async {
    final db = await database;
    final rows = await db.query('todos');
    return rows.map(QuickTodo.fromMap).toList();
  }

  Future<void> upsertTodo(QuickTodo todo) async {
    final db = await database;
    await db.insert('todos', todo.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTodo(String id) async {
    final db = await database;
    await db.delete('todos', where: 'id = ?', whereArgs: [id]);
  }

  // Slips
  Future<List<SlipEvent>> getSlips() async {
    final db = await database;
    final rows = await db.query('slips', orderBy: 'timestamp_ms DESC');
    return rows.map(SlipEvent.fromMap).toList();
  }

  Future<void> insertSlip(SlipEvent slip) async {
    final db = await database;
    await db.insert('slips', slip.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // If-Then Rules
  Future<List<IfThenRule>> getIfThenRules() async {
    final db = await database;
    final rows = await db.query('if_then_rules');
    return rows.map(IfThenRule.fromMap).toList();
  }

  Future<void> upsertIfThenRule(IfThenRule rule) async {
    final db = await database;
    await db.insert('if_then_rules', rule.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteIfThenRule(String id) async {
    final db = await database;
    await db.delete('if_then_rules', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<RescueTask>> getRescueTasks() async {
    final db = await database;
    final rows = await db.query('rescue_tasks', orderBy: 'created_at_ms DESC');
    return rows.map(RescueTask.fromMap).toList();
  }

  Future<void> upsertRescueTask(RescueTask task) async {
    final db = await database;
    await db.insert('rescue_tasks', task.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteRescueTask(String id) async {
    final db = await database;
    await db.delete('rescue_tasks', where: 'id = ?', whereArgs: [id]);
  }

  // Drill records
  Future<List<DrillRecord>> getDrillRecords() async {
    final db = await database;
    final rows = await db.query('drill_records', orderBy: 'timestamp_ms DESC');
    return rows.map(DrillRecord.fromMap).toList();
  }

  Future<void> insertDrillRecord(DrillRecord rec) async {
    final db = await database;
    await db.insert('drill_records', rec.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Shop items
  Future<List<RewardShopItem>> getShopItems() async {
    final db = await database;
    final rows = await db.query('shop_items');
    return rows.map(RewardShopItem.fromMap).toList();
  }

  Future<void> upsertShopItem(RewardShopItem item) async {
    final db = await database;
    await db.insert('shop_items', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteShopItem(String id) async {
    final db = await database;
    await db.delete('shop_items', where: 'id = ?', whereArgs: [id]);
  }

  // Progress
  Future<UserProgress> getProgress() async {
    final db = await database;
    final rows = await db.query('user_progress', where: 'id = 1');
    if (rows.isEmpty) return const UserProgress();
    return UserProgress.fromMap(rows.first);
  }

  Future<void> saveProgress(UserProgress progress) async {
    final db = await database;
    await db.insert('user_progress', progress.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---------------------------------------------------------------------------
  // v3.0 Unified Tables (Schema v4)
  // ---------------------------------------------------------------------------

  Future<List<EndriamTask>> getV3Tasks({TaskType? type, bool includeArchived = false}) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];
    if (type != null) {
      whereParts.add('type = ?');
      args.add(type.name);
    }
    if (!includeArchived) {
      whereParts.add('archived = 0');
    }
    final rows = await db.query(
      'v3_tasks',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at_ms ASC',
    );
    return rows.map(EndriamTask.fromDbMap).toList();
  }

  Future<void> upsertV3Task(EndriamTask task) async {
    final db = await database;
    await db.insert('v3_tasks', task.toDbMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteV3Task(String id) async {
    final db = await database;
    await db.delete('v3_tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TaskCompletion>> getV3Completions({String? taskId, String? dateKey}) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];
    if (taskId != null) {
      whereParts.add('task_id = ?');
      args.add(taskId);
    }
    if (dateKey != null) {
      whereParts.add('date_key = ?');
      args.add(dateKey);
    }
    final rows = await db.query(
      'v3_task_completions',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'timestamp_ms DESC',
    );
    return rows.map(TaskCompletion.fromDbMap).toList();
  }

  Future<void> insertV3Completion(TaskCompletion completion) async {
    final db = await database;
    await db.insert(
      'v3_task_completions',
      completion.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteV3Completion(String id) async {
    final db = await database;
    await db.delete('v3_task_completions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<CoinLedgerEntry>> getV3CoinLedger({int? limit}) async {
    final db = await database;
    final rows = await db.query(
      'v3_coin_ledger',
      orderBy: 'timestamp_ms DESC',
      limit: limit,
    );
    return rows.map(CoinLedgerEntry.fromDbMap).toList();
  }

  Future<void> insertV3CoinLedgerEntry(CoinLedgerEntry entry) async {
    final db = await database;
    await db.insert(
      'v3_coin_ledger',
      entry.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<PersonalReason>> getV3Reasons() async {
    final db = await database;
    final rows = await db.query('v3_reasons', orderBy: 'sort_order ASC, created_at_ms ASC');
    return rows.map(PersonalReason.fromDbMap).toList();
  }

  Future<void> upsertV3Reason(PersonalReason reason) async {
    final db = await database;
    await db.insert('v3_reasons', reason.toDbMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteV3Reason(String id) async {
    final db = await database;
    await db.delete('v3_reasons', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<EveningReview>> getV3EveningReviews() async {
    final db = await database;
    final rows = await db.query('v3_evening_reviews', orderBy: 'date_key DESC');
    return rows.map(EveningReview.fromDbMap).toList();
  }

  Future<void> upsertV3EveningReview(EveningReview review) async {
    final db = await database;
    await db.insert(
      'v3_evening_reviews',
      review.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteV3EveningReview(String dateKey) async {
    final db = await database;
    await db.delete('v3_evening_reviews', where: 'date_key = ?', whereArgs: [dateKey]);
  }

  Future<List<UrgeLog>> getV3UrgeLogs() async {
    final db = await database;
    final rows = await db.query('v3_urge_logs', orderBy: 'timestamp_ms DESC');
    return rows.map(UrgeLog.fromDbMap).toList();
  }

  Future<void> insertV3UrgeLog(UrgeLog log) async {
    final db = await database;
    await db.insert('v3_urge_logs', log.toDbMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> hasPledgedOn(String dateKey) async {
    final db = await database;
    final rows = await db.query('v3_pledges', where: 'date_key = ?', whereArgs: [dateKey]);
    return rows.isNotEmpty;
  }

  Future<void> saveV3Pledge(String dateKey, int timestampMs) async {
    final db = await database;
    await db.insert(
      'v3_pledges',
      {'date_key': dateKey, 'pledged_at_ms': timestampMs},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Set<String>> getAwardedMilestoneTiers(String taskId) async {
    final db = await database;
    final rows = await db.query(
      'v3_awarded_milestones',
      columns: ['tier_id'],
      where: 'task_id = ?',
      whereArgs: [taskId],
    );
    return rows.map((r) => r['tier_id'] as String).toSet();
  }

  Future<void> recordAwardedMilestone({
    required String taskId,
    required String tierId,
    required int coinsAwarded,
    required int awardedAtMs,
  }) async {
    final db = await database;
    await db.insert(
      'v3_awarded_milestones',
      {
        'milestone_key': '$taskId:$tierId',
        'task_id': taskId,
        'tier_id': tierId,
        'coins_awarded': coinsAwarded,
        'awarded_at_ms': awardedAtMs,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<String?> getV3Setting(String key) async {
    final db = await database;
    final rows = await db.query('v3_settings', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setV3Setting(String key, String value) async {
    final db = await database;
    await db.insert(
      'v3_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Full export/import payload for Offline JSON & Google Drive Backup
  // ---------------------------------------------------------------------------

  static const List<String> _legacyBackupTables = [
    'habits',
    'daily_completion_logs',
    'goals',
    'todos',
    'slips',
    'if_then_rules',
    'drill_records',
    'shop_items',
    'user_progress',
    'hourly_risk',
    'rescue_tasks',
  ];

  static const List<String> _v3BackupTables = [
    'v3_tasks',
    'v3_task_completions',
    'v3_coin_ledger',
    'v3_reasons',
    'v3_evening_reviews',
    'v3_urge_logs',
    'v3_pledges',
    'v3_awarded_milestones',
    'v3_settings',
  ];

  Future<Map<String, dynamic>> exportSnapshot() async {
    final db = await database;
    final payload = <String, dynamic>{
      'schema': 'endriam_backup_v1',
      'backup_format_version': 3,
      'db_version': currentVersion,
      'exported_at': DateTime.now().toIso8601String(),
    };
    for (final table in [..._legacyBackupTables, ..._v3BackupTables]) {
      payload[table] = await db.query(table);
    }
    return payload;
  }

  Future<void> restoreSnapshot(
    Map<String, dynamic> data, {
    RestoreMode mode = RestoreMode.replace,
  }) async {
    if (data['schema'] != 'endriam_backup_v1') {
      throw const FormatException('Unsupported Endriam backup file.');
    }
    final db = await database;
    const appendOnlyTables = {
      'v3_task_completions',
      'v3_coin_ledger',
      'v3_urge_logs',
    };
    await db.transaction((txn) async {
      for (final table in _legacyBackupTables) {
        if (mode == RestoreMode.replace) {
          await txn.delete(table);
        }
        final rows = (data[table] as List?) ?? const [];
        for (final r in rows) {
          await txn.insert(
            table,
            Map<String, Object?>.from(r as Map),
            conflictAlgorithm: mode == RestoreMode.merge
                ? ConflictAlgorithm.ignore
                : ConflictAlgorithm.replace,
          );
        }
      }
      for (final table in _v3BackupTables) {
        if (!data.containsKey(table)) continue;
        if (mode == RestoreMode.replace) {
          await txn.delete(table);
        }
        final rows = (data[table] as List?) ?? const [];
        final algo = (mode == RestoreMode.merge && appendOnlyTables.contains(table))
            ? ConflictAlgorithm.ignore
            : ConflictAlgorithm.replace;
        for (final r in rows) {
          await txn.insert(
            table,
            Map<String, Object?>.from(r as Map),
            conflictAlgorithm: algo,
          );
        }
      }
    });
  }
}
