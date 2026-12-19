import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

/// Offline-first SQLite database. Strictly 0 pre-loaded habits on fresh install.
class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, 'endriam_v1.db');
    _db = await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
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

    await db.insert('user_progress', const UserProgress().toMap());
    // Default custom real-life rewards matching HTML v1.4.4
    await db.insert('shop_items', const RewardShopItem(id: 'rw1', title: '1 hr Guilt-Free Gaming', coinCost: 100).toMap());
    await db.insert('shop_items', const RewardShopItem(id: 'rw2', title: 'Watch a Movie / Episode', coinCost: 180).toMap());
    await db.insert('shop_items', const RewardShopItem(id: 'rw3', title: 'Favorite Coffee / Treat', coinCost: 75).toMap());
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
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
  }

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

  // Full export/import payload for Offline JSON & Gist Backup
  Future<Map<String, dynamic>> exportSnapshot() async {
    final db = await database;
    return {
      'schema': 'endriam_backup_v1',
      'exported_at': DateTime.now().toIso8601String(),
      'habits': await db.query('habits'),
      'daily_completion_logs': await db.query('daily_completion_logs'),
      'goals': await db.query('goals'),
      'todos': await db.query('todos'),
      'slips': await db.query('slips'),
      'if_then_rules': await db.query('if_then_rules'),
      'drill_records': await db.query('drill_records'),
      'shop_items': await db.query('shop_items'),
      'user_progress': await db.query('user_progress'),
      'hourly_risk': await db.query('hourly_risk'),
      'rescue_tasks': await db.query('rescue_tasks'),
    };
  }

  Future<void> restoreSnapshot(Map<String, dynamic> data) async {
    if (data['schema'] != 'endriam_backup_v1') {
      throw const FormatException('Unsupported Endriam backup file.');
    }
    final db = await database;
    await db.transaction((txn) async {
      final tables = [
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
      for (final table in tables) {
        await txn.delete(table);
        final rows = (data[table] as List?) ?? const [];
        for (final r in rows) {
          await txn.insert(table, Map<String, Object?>.from(r as Map),
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }
}
