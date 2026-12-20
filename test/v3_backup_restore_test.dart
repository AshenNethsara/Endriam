import 'dart:io';
import 'package:endriam/data/db/app_database.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Phone A -> Phone B lossless JSON export/import (Replace) and safe Merge mode', () async {
    final tmpDir = await Directory.systemTemp.createTemp('endriam_backup_test_');
    final phoneAPath = '${tmpDir.path}/phone_a.db';
    final phoneBPath = '${tmpDir.path}/phone_b.db';

    try {
      // --- Phone A: populate v3 data ---
      final dbA = await AppDatabase.openAtPath(phoneAPath);
      await dbA.upsertV3Task(
        EndriamTask(
          id: 'task_a1',
          type: TaskType.daily,
          title: 'Morning Walk',
          tags: const ['health'],
          createdAtMs: 1000,
          updatedAtMs: 1000,
        ),
      );
      await dbA.upsertV3Reason(
        const PersonalReason(
          id: 'reason_a1',
          text: 'Clear mind for studies',
          sortOrder: 0,
          createdAtMs: 1000,
        ),
      );
      await dbA.upsertV3EveningReview(
        const EveningReview(
          dateKey: '2026-12-20',
          outcome: ReviewOutcome.clean,
          difficulty: ReviewDifficulty.easy,
          note: 'Calm evening',
          timestampMs: 2000,
        ),
      );
      await dbA.insertV3UrgeLog(
        const UrgeLog(
          id: 'urge_a1',
          triggerNote: 'Late night scrolling',
          breathingCompleted: true,
          timestampMs: 3000,
        ),
      );
      await dbA.setV3Setting('savings_unit_label', 'hours');
      await dbA.setV3Setting('savings_daily_rate', '2.0');

      final snapshot = await dbA.exportSnapshot();
      expect(snapshot['schema'], 'endriam_backup_v1');
      expect(snapshot['backup_format_version'], 3);
      expect(snapshot['db_version'], AppDatabase.currentVersion);
      await dbA.close();

      // --- Phone B (Replace mode): fresh device restores 100% of Phone A ---
      final dbB = await AppDatabase.openAtPath(phoneBPath);
      await dbB.restoreSnapshot(snapshot, mode: RestoreMode.replace);

      final tasksB = await dbB.getV3Tasks();
      final reasonsB = await dbB.getV3Reasons();
      final reviewsB = await dbB.getV3EveningReviews();
      final urgesB = await dbB.getV3UrgeLogs();

      expect(tasksB.any((t) => t.id == 'task_a1' && t.title == 'Morning Walk'), isTrue);
      expect(reasonsB.any((r) => r.id == 'reason_a1' && r.text == 'Clear mind for studies'), isTrue);
      expect(reviewsB.any((r) => r.dateKey == '2026-12-20' && r.outcome == ReviewOutcome.clean), isTrue);
      expect(urgesB.any((u) => u.id == 'urge_a1' && u.breathingCompleted), isTrue);
      expect(await dbB.getV3Setting('savings_unit_label'), 'hours');

      // --- Phone B (Merge mode): add local-only task on Phone B, then merge Phone A snapshot ---
      await dbB.upsertV3Task(
        EndriamTask(
          id: 'task_b_local',
          type: TaskType.todo,
          title: 'Local Phone B Task',
          createdAtMs: 5000,
          updatedAtMs: 5000,
        ),
      );

      await dbB.restoreSnapshot(snapshot, mode: RestoreMode.merge);
      final mergedTasks = await dbB.getV3Tasks();
      expect(mergedTasks.any((t) => t.id == 'task_a1'), isTrue);
      expect(mergedTasks.any((t) => t.id == 'task_b_local'), isTrue);

      await dbB.close();
    } finally {
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    }
  });
}
