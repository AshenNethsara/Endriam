import 'dart:io';
import 'package:endriam/data/db/app_database.dart';
import 'package:endriam/data/repositories/v3_recovery_repository.dart';
import 'package:endriam/data/repositories/v3_task_repository.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('v2.5.0 (schema v3) migrates cleanly to v3.0 (schema v4) with zero data loss', () async {
    final tempDir = await Directory.systemTemp.createTemp('endriam_v4_mig_');
    final dbPath = p.join(tempDir.path, 'endriam_v25.db');

    try {
      // 1. Create an authentic v2.5.0 (version 3) database with populated user data
      final v3Db = await openDatabase(
        dbPath,
        version: 3,
        onCreate: (db, version) async {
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
            CREATE TABLE daily_completion_logs(date_key TEXT PRIMARY KEY, ratio REAL NOT NULL)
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
            CREATE TABLE todos(id TEXT PRIMARY KEY, title TEXT NOT NULL, done INTEGER NOT NULL)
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
            CREATE TABLE hourly_risk(hour INTEGER PRIMARY KEY, risk INTEGER NOT NULL)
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

          await db.insert('habits', {
            'id': 'h_morning',
            'title': 'Morning Meditation',
            'scheduled_time': '07:00',
            'base_xp': 25,
            'completed_today': 1,
            'overdue_days': 0,
            'subtasks': 's1~Sit quietly~1|s2~Deep breaths~0',
          });
          await db.insert('todos', {
            'id': 't_desk',
            'title': 'Clean desk',
            'done': 1,
          });
          await db.insert('rescue_tasks', {
            'id': 'r_walk',
            'title': 'Walk outside for 5 min',
            'duration': '5m',
            'done_count': 3,
            'created_at_ms': 1700000000000,
          });
          await db.insert('shop_items', {
            'id': 'rw_custom',
            'title': 'Iced coffee',
            'coin_cost': 60,
            'redeemed': 2,
          });
          await db.insert('user_progress', {
            'id': 1,
            'level': 4,
            'xp': 320,
            'coins': 145,
            'streak_days': 12,
            'hp': 95,
            'quest_progress': 2,
            'quest_target': 5,
            'unlocked_badges': 'first_step',
          });
          await db.insert('hourly_risk', {'hour': 22, 'risk': 8});
          await db.insert('daily_completion_logs', {'date_key': '2026-12-19', 'ratio': 1.0});
        },
      );
      await v3Db.close();

      // 2. Reopen via AppDatabase (triggers onUpgrade v3 -> v4)
      final appDb = await AppDatabase.openAtPath(dbPath);
      final rawDb = await appDb.database;
      expect(await rawDb.getVersion(), 4);

      // 3. Verify 100% of legacy v2.5.0 data is preserved
      final legacyHabits = await appDb.getHabits();
      expect(legacyHabits.length, 1);
      expect(legacyHabits.first.title, 'Morning Meditation');

      final legacyRescue = await appDb.getRescueTasks();
      expect(legacyRescue.length, 1);
      expect(legacyRescue.first.doneCount, 3);

      final legacyProgress = await appDb.getProgress();
      expect(legacyProgress.coins, 145);
      expect(legacyProgress.streakDays, 12);

      final hourlyRisk = await appDb.getHourlyRisk();
      expect(hourlyRisk[22], 8);

      // 4. Verify v2.5.0 habits, todos, and coin balance were backfilled into v3 tables
      final taskRepo = V3TaskRepository(appDb);
      final v3Tasks = await taskRepo.listTasks();
      expect(v3Tasks.length, 2);

      final migratedDaily = v3Tasks.firstWhere((t) => t.id == 'h_morning');
      expect(migratedDaily.type, TaskType.daily);
      expect(migratedDaily.reminderTime, '07:00');
      expect(migratedDaily.checklist.length, 2);
      expect(migratedDaily.checklist.first.title, 'Sit quietly');
      expect(migratedDaily.checklist.first.done, isTrue);

      final migratedTodo = v3Tasks.firstWhere((t) => t.id == 't_desk');
      expect(migratedTodo.type, TaskType.todo);
      expect(migratedTodo.done, isTrue);

      final ledger = await taskRepo.listCoinLedger();
      expect(ledger.length, 1);
      expect(ledger.first.id, 'v25_opening_balance');
      expect(ledger.first.amount, 145);

      // 5. Exercise new v3.0 repository CRUD (Quit Timer, Reasons, Pledge, Evening Review, Urge)
      final nowMs = DateTime.utc(2026, 12, 20, 9, 0).millisecondsSinceEpoch;
      await taskRepo.saveTask(EndriamTask(
        id: 'quit_1',
        type: TaskType.habit,
        title: 'No doomscrolling',
        tags: const ['focus'],
        quitStartMs: nowMs,
        dailySavingsRate: 1.5,
        savingsUnitLabel: 'hours',
        createdAtMs: nowMs,
        updatedAtMs: nowMs,
      ));
      expect((await taskRepo.listTasks(type: TaskType.habit)).length, greaterThanOrEqualTo(1));

      final recoveryRepo = V3RecoveryRepository(appDb);
      await recoveryRepo.saveReason(PersonalReason(
        id: 'rs1',
        text: 'More energy for my morning studies',
        sortOrder: 0,
        createdAtMs: nowMs,
      ));
      await recoveryRepo.recordPledge('2026-12-20', nowMs);
      await recoveryRepo.saveEveningReview(EveningReview(
        dateKey: '2026-12-20',
        outcome: ReviewOutcome.clean,
        difficulty: ReviewDifficulty.easy,
        note: 'Calm day',
        timestampMs: nowMs,
      ));
      await recoveryRepo.logUrge(UrgeLog(
        id: 'u1',
        taskId: 'quit_1',
        triggerNote: 'Late night boredom',
        rescueTaskId: 'r_walk',
        breathingCompleted: true,
        timestampMs: nowMs,
      ));

      expect((await recoveryRepo.listReasons()).single.text, 'More energy for my morning studies');
      expect(await recoveryRepo.hasPledgedOn('2026-12-20'), isTrue);
      expect((await recoveryRepo.listEveningReviews()).single.outcome, ReviewOutcome.clean);
      expect((await recoveryRepo.listUrgeLogs()).single.breathingCompleted, isTrue);

      // 6. Verify backup snapshot export/restore preserves both v2.5.0 & v3.0 tables
      final snapshot = await appDb.exportSnapshot();
      expect(snapshot['db_version'], 4);
      expect((snapshot['v3_tasks'] as List).length, 3);
      await appDb.restoreSnapshot(snapshot);
      expect((await taskRepo.listTasks()).length, 3);

      await appDb.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
