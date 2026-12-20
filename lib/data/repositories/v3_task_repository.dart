import '../../domain/entities/v3_entities.dart';
import '../db/app_database.dart';

/// Typed repository for v3.0 unified tasks (Habits, Dailies, To-Dos, Quit Timers)
/// and their completion / coin ledger records.
class V3TaskRepository {
  final AppDatabase _db;

  const V3TaskRepository(this._db);

  Future<List<EndriamTask>> listTasks({TaskType? type, bool includeArchived = false}) =>
      _db.getV3Tasks(type: type, includeArchived: includeArchived);

  Future<void> saveTask(EndriamTask task) => _db.upsertV3Task(task);

  Future<void> deleteTask(String id) => _db.deleteV3Task(id);

  Future<List<TaskCompletion>> listCompletions({String? taskId, String? dateKey}) =>
      _db.getV3Completions(taskId: taskId, dateKey: dateKey);

  Future<void> recordCompletion(TaskCompletion completion) => _db.insertV3Completion(completion);

  Future<void> removeCompletion(String id) => _db.deleteV3Completion(id);

  Future<List<CoinLedgerEntry>> listCoinLedger({int? limit}) =>
      _db.getV3CoinLedger(limit: limit);

  Future<void> appendCoinLedger(CoinLedgerEntry entry) =>
      _db.insertV3CoinLedgerEntry(entry);

  Future<Set<String>> awardedMilestoneTiers(String taskId) =>
      _db.getAwardedMilestoneTiers(taskId);

  Future<void> markMilestoneAwarded({
    required String taskId,
    required String tierId,
    required int coinsAwarded,
    required int awardedAtMs,
  }) =>
      _db.recordAwardedMilestone(
        taskId: taskId,
        tierId: tierId,
        coinsAwarded: coinsAwarded,
        awardedAtMs: awardedAtMs,
      );
}
