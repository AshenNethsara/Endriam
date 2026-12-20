import 'dart:convert';
import 'package:sqflite/sqflite.dart';

/// Isolated schema v3 -> v4 migration for Endriam v3.0.
///
/// Guarantees:
/// - Keeps all 11 existing v2.5.0 tables intact (zero data loss).
/// - Creates the unified v3.0 tables (`v3_tasks`, `v3_task_completions`,
///   `v3_coin_ledger`, `v3_reasons`, `v3_evening_reviews`, `v3_urge_logs`,
///   `v3_pledges`, `v3_awarded_milestones`, `v3_settings`).
/// - Idempotently backfills existing v2.5.0 `habits`, `todos`, and
///   `user_progress.coins` into the v3.0 tables.
class V4Migration {
  const V4Migration._();

  static const int targetVersion = 4;

  static Future<void> createV4Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_tasks(
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        tags TEXT NOT NULL DEFAULT '[]',
        polarity TEXT NOT NULL DEFAULT 'positive',
        schedule_json TEXT NOT NULL DEFAULT '{"type":"daily","weekdays":[1,2,3,4,5,6,7],"intervalDays":1,"anchorDateKey":null}',
        checklist_json TEXT NOT NULL DEFAULT '[]',
        due_date_key TEXT,
        reminder_time TEXT,
        quit_start_ms INTEGER,
        daily_savings_rate REAL NOT NULL DEFAULT 0.0,
        savings_unit_label TEXT NOT NULL DEFAULT '',
        done INTEGER NOT NULL DEFAULT 0,
        archived INTEGER NOT NULL DEFAULT 0,
        created_at_ms INTEGER NOT NULL DEFAULT 0,
        updated_at_ms INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_task_completions(
        id TEXT PRIMARY KEY,
        task_id TEXT NOT NULL,
        date_key TEXT NOT NULL,
        kind TEXT NOT NULL,
        delta_coins INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        timestamp_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_v3_completions_task_date
      ON v3_task_completions(task_id, date_key)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_coin_ledger(
        id TEXT PRIMARY KEY,
        amount INTEGER NOT NULL,
        reason TEXT NOT NULL,
        reference_id TEXT,
        timestamp_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_v3_coin_ledger_ts
      ON v3_coin_ledger(timestamp_ms DESC)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_reasons(
        id TEXT PRIMARY KEY,
        text TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at_ms INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_evening_reviews(
        date_key TEXT PRIMARY KEY,
        outcome TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        timestamp_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_urge_logs(
        id TEXT PRIMARY KEY,
        task_id TEXT,
        trigger_note TEXT NOT NULL DEFAULT '',
        rescue_task_id TEXT,
        breathing_completed INTEGER NOT NULL DEFAULT 0,
        timestamp_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_v3_urge_logs_ts
      ON v3_urge_logs(timestamp_ms DESC)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_pledges(
        date_key TEXT PRIMARY KEY,
        pledged_at_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_awarded_milestones(
        milestone_key TEXT PRIMARY KEY,
        task_id TEXT NOT NULL,
        tier_id TEXT NOT NULL,
        coins_awarded INTEGER NOT NULL,
        awarded_at_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS v3_settings(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  /// Runs inside `onUpgrade` when upgrading from schema v3 (v2.5.0) to v4 (v3.0).
  static Future<void> migrateFromV3(DatabaseExecutor db, {int? nowMs}) async {
    await createV4Tables(db);
    final ts = nowMs ?? DateTime.now().millisecondsSinceEpoch;

    // 1. Backfill existing v2.5.0 habits -> v3_tasks as type = 'daily'
    final habits = await db.query('habits');
    for (final h in habits) {
      final id = h['id'] as String? ?? '';
      if (id.isEmpty) continue;
      final title = h['title'] as String? ?? '';
      final scheduledTime = (h['scheduled_time'] as String?)?.trim();
      final rawSubtasks = h['subtasks'] as String? ?? '';
      final checklistJson = _convertLegacySubtasksToChecklist(rawSubtasks);

      await db.insert(
        'v3_tasks',
        {
          'id': id,
          'type': 'daily',
          'title': title,
          'notes': '',
          'tags': '[]',
          'polarity': 'positive',
          'schedule_json':
              '{"type":"daily","weekdays":[1,2,3,4,5,6,7],"intervalDays":1,"anchorDateKey":null}',
          'checklist_json': checklistJson,
          'due_date_key': null,
          'reminder_time': (scheduledTime != null && scheduledTime.isNotEmpty) ? scheduledTime : null,
          'quit_start_ms': null,
          'daily_savings_rate': 0.0,
          'savings_unit_label': '',
          'done': 0,
          'archived': 0,
          'created_at_ms': ts,
          'updated_at_ms': ts,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // 2. Backfill existing v2.5.0 todos -> v3_tasks as type = 'todo'
    final todos = await db.query('todos');
    for (final t in todos) {
      final id = t['id'] as String? ?? '';
      if (id.isEmpty) continue;
      final title = t['title'] as String? ?? '';
      final done = (t['done'] as num?)?.toInt() == 1 ? 1 : 0;

      await db.insert(
        'v3_tasks',
        {
          'id': id,
          'type': 'todo',
          'title': title,
          'notes': '',
          'tags': '[]',
          'polarity': 'positive',
          'schedule_json':
              '{"type":"daily","weekdays":[1,2,3,4,5,6,7],"intervalDays":1,"anchorDateKey":null}',
          'checklist_json': '[]',
          'due_date_key': null,
          'reminder_time': null,
          'quit_start_ms': null,
          'daily_savings_rate': 0.0,
          'savings_unit_label': '',
          'done': done,
          'archived': 0,
          'created_at_ms': ts,
          'updated_at_ms': ts,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // 3. Preserve existing coin balance as an opening ledger entry
    final progressRows = await db.query('user_progress', where: 'id = 1');
    if (progressRows.isNotEmpty) {
      final coins = (progressRows.first['coins'] as num?)?.toInt() ?? 0;
      if (coins > 0) {
        await db.insert(
          'v3_coin_ledger',
          {
            'id': 'v25_opening_balance',
            'amount': coins,
            'reason': 'v2.5.0_opening_balance',
            'reference_id': null,
            'timestamp_ms': ts,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  /// Converts v2.5.0 pipe/tilde-delimited subtasks string (`id~title~0|...`)
  /// or JSON list into v3.0 ChecklistItem JSON array.
  static String _convertLegacySubtasksToChecklist(String raw) {
    if (raw.trim().isEmpty) return '[]';
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final items = <Map<String, dynamic>>[];
        for (var i = 0; i < decoded.length; i++) {
          final e = decoded[i];
          if (e is Map) {
            items.add({
              'id': (e['id'] ?? 'sub_$i').toString(),
              'title': (e['title'] ?? '').toString(),
              'done': e['done'] == true || e['done'] == 1,
            });
          }
        }
        return jsonEncode(items);
      }
    } catch (_) {
      // Fallback: v2.5.0 pipe-delimited format
      final items = <Map<String, dynamic>>[];
      final parts = raw.split('|');
      for (var i = 0; i < parts.length; i++) {
        final seg = parts[i].split('~');
        if (seg.length >= 3) {
          items.add({
            'id': seg[0].isEmpty ? 'sub_$i' : seg[0],
            'title': seg[1],
            'done': seg[2] == '1' || seg[2] == 'true',
          });
        }
      }
      if (items.isNotEmpty) return jsonEncode(items);
    }
    return '[]';
  }
}
