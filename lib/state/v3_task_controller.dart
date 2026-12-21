import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/services/notification_service.dart';
import '../data/db/app_database.dart';
import '../data/models/models.dart';
import '../data/repositories/v3_task_repository.dart';
import '../domain/calculators/avatar_stage_calculator.dart';
import '../domain/calculators/coin_rules_engine.dart';
import '../domain/calculators/schedule_engine.dart';
import '../domain/calculators/streak_calculator.dart';
import '../domain/entities/v3_entities.dart';

class V3TaskState {
  final List<EndriamTask> tasks;
  final List<TaskCompletion> completions;
  final List<RewardShopItem> shopItems;
  final List<CoinLedgerEntry> coinLedger;
  final Map<String, Set<String>> awardedMilestonesByTask;
  final int coinBalance;
  final int lifetimePositivePoints;
  final CoinRulesConfig coinConfig;
  final String? selectedTag;
  final bool loading;

  const V3TaskState({
    this.tasks = const [],
    this.completions = const [],
    this.shopItems = const [],
    this.coinLedger = const [],
    this.awardedMilestonesByTask = const {},
    this.coinBalance = 0,
    this.lifetimePositivePoints = 0,
    this.coinConfig = const CoinRulesConfig(),
    this.selectedTag,
    this.loading = false,
  });

  V3TaskState copyWith({
    List<EndriamTask>? tasks,
    List<TaskCompletion>? completions,
    List<RewardShopItem>? shopItems,
    List<CoinLedgerEntry>? coinLedger,
    Map<String, Set<String>>? awardedMilestonesByTask,
    int? coinBalance,
    int? lifetimePositivePoints,
    CoinRulesConfig? coinConfig,
    String? selectedTag,
    bool clearSelectedTag = false,
    bool? loading,
  }) =>
      V3TaskState(
        tasks: tasks ?? this.tasks,
        completions: completions ?? this.completions,
        shopItems: shopItems ?? this.shopItems,
        coinLedger: coinLedger ?? this.coinLedger,
        awardedMilestonesByTask: awardedMilestonesByTask ?? this.awardedMilestonesByTask,
        coinBalance: coinBalance ?? this.coinBalance,
        lifetimePositivePoints: lifetimePositivePoints ?? this.lifetimePositivePoints,
        coinConfig: coinConfig ?? this.coinConfig,
        selectedTag: clearSelectedTag ? null : (selectedTag ?? this.selectedTag),
        loading: loading ?? this.loading,
      );

  AvatarProgress get avatarProgress => AvatarStageCalculator.evaluate(lifetimePositivePoints);

  List<String> get allTags {
    final set = <String>{};
    for (final t in tasks) {
      if (!t.archived) {
        for (final tag in t.tags) {
          final clean = tag.trim();
          if (clean.isNotEmpty) set.add(clean);
        }
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  List<EndriamTask> _filteredByType(TaskType type) {
    return tasks.where((t) {
      if (t.archived || t.type != type) return false;
      if (selectedTag == null || selectedTag!.isEmpty) return true;
      return t.tags.any((tag) => tag.toLowerCase() == selectedTag!.toLowerCase());
    }).toList();
  }

  List<EndriamTask> get habits => _filteredByType(TaskType.habit);

  List<EndriamTask> dailiesDueOn(String dateKey) =>
      _filteredByType(TaskType.daily).where((t) => ScheduleEngine.isDueOn(t.schedule, dateKey)).toList();

  List<EndriamTask> get allDailies => _filteredByType(TaskType.daily);

  List<EndriamTask> get todos => _filteredByType(TaskType.todo);

  List<EndriamTask> get quitTimers => _filteredByType(TaskType.quitTimer);

  bool isDailyCompletedOn(String taskId, String dateKey) => completions.any(
        (c) => c.taskId == taskId && c.dateKey == dateKey && c.kind == CompletionKind.complete,
      );

  int habitTapsOn(String taskId, String dateKey, {required bool positive}) {
    final targetKind = positive ? CompletionKind.positiveTap : CompletionKind.negativeTap;
    return completions
        .where((c) => c.taskId == taskId && c.dateKey == dateKey && c.kind == targetKind)
        .length;
  }

  StreakSummary streakForDaily(EndriamTask task, String todayKey) {
    final completedDates = completions
        .where((c) => c.taskId == task.id && c.kind == CompletionKind.complete)
        .map((c) => c.dateKey)
        .toSet();
    return StreakCalculator.calculateDailyStreak(
      schedule: task.schedule,
      completedDateKeys: completedDates,
      todayKey: todayKey,
    );
  }

  QuitProgressSummary quitSummaryFor(EndriamTask task, int nowMs) {
    final startMs = task.quitStartMs ?? task.createdAtMs;
    final events = completions.where((c) => c.taskId == task.id).toList();
    return StreakCalculator.evaluateQuitProgress(
      initialStartMs: startMs,
      nowMs: nowMs,
      events: events,
    );
  }

  /// Longest elapsed duration across active Quit Timers (used for milestone tiers).
  Duration longestQuitElapsed(int nowMs) {
    var best = Duration.zero;
    for (final qt in quitTimers) {
      final elapsed = quitSummaryFor(qt, nowMs).currentElapsed;
      if (elapsed > best) best = elapsed;
    }
    return best;
  }
}

class V3TaskController extends StateNotifier<V3TaskState> {
  final V3TaskRepository? _repo;
  final AppDatabase? _db;
  final bool _useDb;
  final DateTime Function() _clock;
  final Uuid _uuid = const Uuid();
  final Set<String> _lifetimeAwardedDailyKeys = <String>{};
  final Set<String> _lifetimeAwardedTodoIds = <String>{};

  static const String globalMilestoneScope = 'global_recovery';

  V3TaskController({
    AppDatabase? db,
    V3TaskState? initialState,
    bool useDb = true,
    DateTime Function()? clock,
  })  : _db = useDb ? (db ?? AppDatabase.instance) : null,
        _repo = useDb ? V3TaskRepository(db ?? AppDatabase.instance) : null,
        _useDb = useDb,
        _clock = clock ?? DateTime.now,
        super(initialState ?? V3TaskState(loading: useDb)) {
    if (_useDb) {
      load();
    }
  }

  String get todayKey => CalendarDateKey.fromDate(_clock());

  Future<void> load() async {
    if (!_useDb || _repo == null || _db == null) return;
    state = state.copyWith(loading: true);
    try {
      final tasks = await _repo.listTasks();
      final completions = await _repo.listCompletions();
      final shopItems = await _db.getShopItems();
      final ledger = await _repo.listCoinLedger(limit: 50);
      final progress = await _db.getProgress();
      final earnStr = await _db.getV3Setting('coins_earn_per_task');
      final missStr = await _db.getV3Setting('coins_penalty_per_miss');
      final lifetimeStr = await _db.getV3Setting('avatar_lifetime_points');

      final config = CoinRulesConfig(
        earnPerTask: int.tryParse(earnStr ?? '') ?? 10,
        penaltyPerMiss: int.tryParse(missStr ?? '') ?? 3,
        negativeHabitPenalty: int.tryParse(missStr ?? '') ?? 3,
      ).normalized();

      final positiveCompletionCount = completions
          .where((c) => c.kind == CompletionKind.complete || c.kind == CompletionKind.positiveTap)
          .length;
      final storedLifetime = int.tryParse(lifetimeStr ?? '') ?? 0;
      final lifetimePoints =
          storedLifetime > positiveCompletionCount ? storedLifetime : positiveCompletionCount;

      final awardedMap = <String, Set<String>>{
        globalMilestoneScope: await _repo.awardedMilestoneTiers(globalMilestoneScope),
      };
      for (final t in tasks.where((t) => t.type == TaskType.quitTimer)) {
        awardedMap[t.id] = await _repo.awardedMilestoneTiers(t.id);
      }

      state = state.copyWith(
        tasks: tasks,
        completions: completions,
        shopItems: shopItems,
        coinLedger: ledger,
        awardedMilestonesByTask: awardedMap,
        coinBalance: progress.coins,
        lifetimePositivePoints: lifetimePoints,
        coinConfig: config,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }

  void setSelectedTag(String? tag) {
    if (tag == null || tag.isEmpty) {
      state = state.copyWith(clearSelectedTag: true);
    } else {
      state = state.copyWith(selectedTag: tag);
    }
  }

  Future<void> updateCoinRules({
    required int earnPerTask,
    required int penaltyPerMiss,
  }) async {
    final normalized = CoinRulesConfig(
      earnPerTask: earnPerTask,
      penaltyPerMiss: penaltyPerMiss,
      negativeHabitPenalty: penaltyPerMiss,
    ).normalized();

    state = state.copyWith(coinConfig: normalized);
    if (_useDb && _db != null) {
      await _db.setV3Setting('coins_earn_per_task', '${normalized.earnPerTask}');
      await _db.setV3Setting('coins_penalty_per_miss', '${normalized.penaltyPerMiss}');
    }
  }

  Future<void> saveTask({
    String? existingId,
    required TaskType type,
    required String title,
    String notes = '',
    List<String> tags = const [],
    HabitPolarity polarity = HabitPolarity.positive,
    DailySchedule schedule = const DailySchedule.everyDay(),
    List<ChecklistItem> checklist = const [],
    String? dueDateKey,
    String? reminderTime,
    int? quitStartMs,
    double dailySavingsRate = 0.0,
    String savingsUnitLabel = '',
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;

    final nowMs = _clock().millisecondsSinceEpoch;
    final cleanTags = tags.map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty).toSet().toList();
    final existing = existingId == null
        ? null
        : state.tasks.cast<EndriamTask?>().firstWhere((t) => t?.id == existingId, orElse: () => null);

    final task = EndriamTask(
      id: existing?.id ?? _uuid.v4(),
      type: type,
      title: cleanTitle,
      notes: notes.trim(),
      tags: cleanTags,
      polarity: polarity,
      schedule: schedule,
      checklist: checklist,
      dueDateKey: dueDateKey?.trim().isEmpty == true ? null : dueDateKey?.trim(),
      reminderTime: reminderTime?.trim().isEmpty == true ? null : reminderTime?.trim(),
      quitStartMs: type == TaskType.quitTimer ? (quitStartMs ?? existing?.quitStartMs ?? nowMs) : null,
      dailySavingsRate: dailySavingsRate < 0 ? 0.0 : dailySavingsRate,
      savingsUnitLabel: savingsUnitLabel.trim(),
      done: existing?.done ?? false,
      archived: false,
      createdAtMs: existing?.createdAtMs ?? nowMs,
      updatedAtMs: nowMs,
    );

    final nextTasks = existing == null
        ? [...state.tasks, task]
        : state.tasks.map((t) => t.id == task.id ? task : t).toList();
    state = state.copyWith(tasks: nextTasks);

    if (_useDb && _repo != null) {
      await _repo.saveTask(task);
      try {
        if (task.reminderTime != null && task.reminderTime!.isNotEmpty) {
          await NotificationService.instance.scheduleDiscreetTaskReminder(
            taskId: task.id,
            reminderTime: task.reminderTime!,
          );
        } else {
          await NotificationService.instance.cancelTaskReminder(task.id);
        }
      } catch (_) {}
    }
  }

  Future<void> deleteTask(String id) async {
    final remaining = state.tasks.where((t) => t.id != id).toList();
    final activeTag = state.selectedTag;
    final tagStillExists = activeTag != null && remaining.any((t) => t.tags.contains(activeTag));
    state = state.copyWith(
      tasks: remaining,
      clearSelectedTag: activeTag != null && !tagStillExists,
    );
    if (_useDb && _repo != null) {
      await _repo.deleteTask(id);
      try {
        await NotificationService.instance.cancelTaskReminder(id);
      } catch (_) {}
    }
  }

  Future<int> tapHabit(String taskId, {required bool positive}) async {
    final nowMs = _clock().millisecondsSinceEpoch;
    final delta = positive
        ? CoinRulesEngine.coinsForCompletion(state.coinConfig)
        : CoinRulesEngine.coinsForNegativeHabit(state.coinConfig);
    final nextBalance = CoinRulesEngine.applyDelta(state.coinBalance, delta);
    // Avatar lifetime points NEVER decrease on negative taps
    final nextLifetime = positive ? state.lifetimePositivePoints + 1 : state.lifetimePositivePoints;

    final completion = TaskCompletion(
      id: _uuid.v4(),
      taskId: taskId,
      dateKey: todayKey,
      kind: positive ? CompletionKind.positiveTap : CompletionKind.negativeTap,
      deltaCoins: delta,
      timestampMs: nowMs,
    );

    final ledgerEntry = delta != 0
        ? CoinLedgerEntry(
            id: _uuid.v4(),
            amount: delta,
            reason: positive ? 'habit_positive' : 'habit_negative',
            referenceId: taskId,
            timestampMs: nowMs,
          )
        : null;

    state = state.copyWith(
      completions: [completion, ...state.completions],
      coinBalance: nextBalance,
      lifetimePositivePoints: nextLifetime,
      coinLedger: ledgerEntry == null ? state.coinLedger : [ledgerEntry, ...state.coinLedger],
    );

    await _persistCompletionAndCoins(
      completion: completion,
      nextBalance: nextBalance,
      nextLifetimePoints: nextLifetime,
      ledgerEntry: ledgerEntry,
    );
    return delta;
  }

  /// Applies the gentle miss penalty for a missed Daily.
  /// Strictly follows CoinRulesEngine: never below 0, 0 if disabled, NEVER touches avatar or level.
  Future<int> applyMissedDailyPenalty(String taskId, {String? dateKey}) async {
    final nowMs = _clock().millisecondsSinceEpoch;
    final delta = CoinRulesEngine.coinsForMiss(state.coinConfig);
    final nextBalance = CoinRulesEngine.applyDelta(state.coinBalance, delta);

    final completion = TaskCompletion(
      id: _uuid.v4(),
      taskId: taskId,
      dateKey: dateKey ?? todayKey,
      kind: CompletionKind.missed,
      deltaCoins: delta,
      timestampMs: nowMs,
    );

    final ledgerEntry = delta != 0
        ? CoinLedgerEntry(
            id: _uuid.v4(),
            amount: delta,
            reason: 'daily_missed',
            referenceId: taskId,
            timestampMs: nowMs,
          )
        : null;

    state = state.copyWith(
      completions: [completion, ...state.completions],
      coinBalance: nextBalance,
      coinLedger: ledgerEntry == null ? state.coinLedger : [ledgerEntry, ...state.coinLedger],
    );

    await _persistCompletionAndCoins(
      completion: completion,
      nextBalance: nextBalance,
      nextLifetimePoints: state.lifetimePositivePoints,
      ledgerEntry: ledgerEntry,
    );
    return delta;
  }

  Future<int> toggleDailyToday(String taskId, {String? dateKey}) async {
    final targetDate = dateKey ?? todayKey;
    final existing = state.completions.cast<TaskCompletion?>().firstWhere(
          (c) =>
              c != null &&
              c.taskId == taskId &&
              c.dateKey == targetDate &&
              c.kind == CompletionKind.complete,
          orElse: () => null,
        );

    if (existing != null) {
      final nextBalance = CoinRulesEngine.applyDelta(state.coinBalance, -existing.deltaCoins);
      state = state.copyWith(
        completions: state.completions.where((c) => c.id != existing.id).toList(),
        coinBalance: nextBalance,
      );
      if (_useDb && _repo != null && _db != null) {
        await _repo.removeCompletion(existing.id);
        final progress = await _db.getProgress();
        await _db.saveProgress(progress.copyWith(coins: nextBalance));
      }
      return -existing.deltaCoins;
    }

    final nowMs = _clock().millisecondsSinceEpoch;
    final delta = CoinRulesEngine.coinsForCompletion(state.coinConfig);
    final nextBalance = CoinRulesEngine.applyDelta(state.coinBalance, delta);
    final dailyAwardKey = '$taskId::$targetDate';
    final alreadyAwardedDaily = _lifetimeAwardedDailyKeys.contains(dailyAwardKey);
    if (!alreadyAwardedDaily) _lifetimeAwardedDailyKeys.add(dailyAwardKey);
    final nextLifetime = alreadyAwardedDaily
        ? state.lifetimePositivePoints
        : state.lifetimePositivePoints + 1;
    final completion = TaskCompletion(
      id: _uuid.v4(),
      taskId: taskId,
      dateKey: targetDate,
      kind: CompletionKind.complete,
      deltaCoins: delta,
      timestampMs: nowMs,
    );
    final ledgerEntry = delta != 0
        ? CoinLedgerEntry(
            id: _uuid.v4(),
            amount: delta,
            reason: 'daily_complete',
            referenceId: taskId,
            timestampMs: nowMs,
          )
        : null;

    state = state.copyWith(
      completions: [completion, ...state.completions],
      coinBalance: nextBalance,
      lifetimePositivePoints: nextLifetime,
      coinLedger: ledgerEntry == null ? state.coinLedger : [ledgerEntry, ...state.coinLedger],
    );

    await _persistCompletionAndCoins(
      completion: completion,
      nextBalance: nextBalance,
      nextLifetimePoints: nextLifetime,
      ledgerEntry: ledgerEntry,
    );
    return delta;
  }

  Future<int> toggleTodo(String taskId) async {
    final idx = state.tasks.indexWhere((t) => t.id == taskId);
    if (idx < 0) return 0;
    final task = state.tasks[idx];
    final nextDone = !task.done;
    final nowMs = _clock().millisecondsSinceEpoch;
    final updated = task.copyWith(done: nextDone, updatedAtMs: nowMs);

    final earnAmt = CoinRulesEngine.coinsForCompletion(state.coinConfig);
    final delta = nextDone ? earnAmt : -earnAmt;
    final nextBalance = CoinRulesEngine.applyDelta(state.coinBalance, delta);
    final alreadyAwardedTodo = _lifetimeAwardedTodoIds.contains(task.id);
    if (nextDone && !alreadyAwardedTodo) _lifetimeAwardedTodoIds.add(task.id);
    final nextLifetime = (nextDone && !alreadyAwardedTodo)
        ? state.lifetimePositivePoints + 1
        : state.lifetimePositivePoints;

    final ledgerEntry = delta != 0
        ? CoinLedgerEntry(
            id: _uuid.v4(),
            amount: delta,
            reason: nextDone ? 'todo_complete' : 'todo_uncheck',
            referenceId: task.id,
            timestampMs: nowMs,
          )
        : null;

    final nextTasks = [...state.tasks]..[idx] = updated;
    state = state.copyWith(
      tasks: nextTasks,
      coinBalance: nextBalance,
      lifetimePositivePoints: nextLifetime,
      coinLedger: ledgerEntry == null ? state.coinLedger : [ledgerEntry, ...state.coinLedger],
    );

    if (_useDb && _repo != null && _db != null) {
      await _repo.saveTask(updated);
      if (ledgerEntry != null) {
        await _repo.appendCoinLedger(ledgerEntry);
        final progress = await _db.getProgress();
        await _db.saveProgress(progress.copyWith(coins: nextBalance));
        await _db.setV3Setting('avatar_lifetime_points', '$nextLifetime');
      }
    }
    return delta;
  }

  Future<void> toggleChecklistItem(String taskId, String itemId) async {
    final idx = state.tasks.indexWhere((t) => t.id == taskId);
    if (idx < 0) return;
    final task = state.tasks[idx];
    final nextList = task.checklist
        .map((item) => item.id == itemId ? item.copyWith(done: !item.done) : item)
        .toList();
    final updated = task.copyWith(
      checklist: nextList,
      updatedAtMs: _clock().millisecondsSinceEpoch,
    );
    final nextTasks = [...state.tasks]..[idx] = updated;
    state = state.copyWith(tasks: nextTasks);

    if (_useDb && _repo != null) {
      await _repo.saveTask(updated);
    }
  }

  Future<void> logQuitEvent(
    String taskId, {
    required bool fullReset,
    String note = '',
  }) async {
    final nowMs = _clock().millisecondsSinceEpoch;
    final completion = TaskCompletion(
      id: _uuid.v4(),
      taskId: taskId,
      dateKey: todayKey,
      kind: fullReset ? CompletionKind.fullReset : CompletionKind.minorLapse,
      deltaCoins: 0,
      note: note.trim(),
      timestampMs: nowMs,
    );

    state = state.copyWith(
      completions: [completion, ...state.completions],
    );

    if (_useDb && _repo != null) {
      await _repo.recordCompletion(completion);
    }
  }

  // ---------------------------------------------------------------------------
  // Phase 3: Custom Real-Life Rewards Shop & Milestone Coins
  // ---------------------------------------------------------------------------

  Future<void> addShopItem({required String title, required int coinCost}) async {
    final clean = title.trim();
    if (clean.isEmpty || coinCost <= 0) return;
    final item = RewardShopItem(
      id: _uuid.v4(),
      title: clean,
      coinCost: coinCost,
      redeemed: 0,
    );
    state = state.copyWith(shopItems: [...state.shopItems, item]);
    if (_useDb && _db != null) {
      await _db.upsertShopItem(item);
    }
  }

  Future<void> deleteShopItem(String id) async {
    state = state.copyWith(
      shopItems: state.shopItems.where((i) => i.id != id).toList(),
    );
    if (_useDb && _db != null) {
      await _db.deleteShopItem(id);
    }
  }

  Future<SpendResult> redeemShopItem(String itemId) async {
    final idx = state.shopItems.indexWhere((i) => i.id == itemId);
    if (idx < 0) return SpendResult(success: false, newBalance: state.coinBalance);
    final item = state.shopItems[idx];
    final result = CoinRulesEngine.spendCoins(state.coinBalance, item.coinCost);
    if (!result.success) return result;

    final nowMs = _clock().millisecondsSinceEpoch;
    final updatedItem = item.copyWith(redeemed: item.redeemed + 1);
    final nextShop = [...state.shopItems]..[idx] = updatedItem;
    final ledgerEntry = CoinLedgerEntry(
      id: _uuid.v4(),
      amount: -item.coinCost,
      reason: 'reward_redeemed:${item.title}',
      referenceId: item.id,
      timestampMs: nowMs,
    );

    state = state.copyWith(
      shopItems: nextShop,
      coinBalance: result.newBalance,
      coinLedger: [ledgerEntry, ...state.coinLedger],
    );

    if (_useDb && _repo != null && _db != null) {
      await _db.upsertShopItem(updatedItem);
      await _repo.appendCoinLedger(ledgerEntry);
      final progress = await _db.getProgress();
      await _db.saveProgress(progress.copyWith(coins: result.newBalance));
    }
    return result;
  }

  /// Claims a reached milestone tier once (24h, 3d, 1w, 2w, 1m, 90d, 1y).
  Future<int> claimMilestone(MilestoneTier tier, {String scopeId = globalMilestoneScope}) async {
    final nowMs = _clock().millisecondsSinceEpoch;
    final already = state.awardedMilestonesByTask[scopeId] ?? const <String>{};
    if (already.contains(tier.id)) return 0;

    final elapsed = state.longestQuitElapsed(nowMs);
    if (elapsed < tier.threshold) return 0;

    final nextBalance = CoinRulesEngine.applyDelta(state.coinBalance, tier.coinReward);
    final nextLifetime = state.lifetimePositivePoints + 2;
    final nextAwarded = Map<String, Set<String>>.from(state.awardedMilestonesByTask);
    nextAwarded[scopeId] = {...already, tier.id};

    final ledgerEntry = CoinLedgerEntry(
      id: _uuid.v4(),
      amount: tier.coinReward,
      reason: 'milestone_${tier.id}',
      referenceId: scopeId,
      timestampMs: nowMs,
    );

    state = state.copyWith(
      coinBalance: nextBalance,
      lifetimePositivePoints: nextLifetime,
      awardedMilestonesByTask: nextAwarded,
      coinLedger: [ledgerEntry, ...state.coinLedger],
    );

    if (_useDb && _repo != null && _db != null) {
      await _repo.markMilestoneAwarded(
        taskId: scopeId,
        tierId: tier.id,
        coinsAwarded: tier.coinReward,
        awardedAtMs: nowMs,
      );
      await _repo.appendCoinLedger(ledgerEntry);
      final progress = await _db.getProgress();
      await _db.saveProgress(progress.copyWith(coins: nextBalance));
      await _db.setV3Setting('avatar_lifetime_points', '$nextLifetime');
    }
    return tier.coinReward;
  }

  Future<void> _persistCompletionAndCoins({
    required TaskCompletion completion,
    required int nextBalance,
    required int nextLifetimePoints,
    required CoinLedgerEntry? ledgerEntry,
  }) async {
    if (!_useDb || _repo == null || _db == null) return;
    await _repo.recordCompletion(completion);
    if (ledgerEntry != null) {
      await _repo.appendCoinLedger(ledgerEntry);
    }
    final progress = await _db.getProgress();
    await _db.saveProgress(progress.copyWith(coins: nextBalance));
    await _db.setV3Setting('avatar_lifetime_points', '$nextLifetimePoints');
  }
}

final v3TaskControllerProvider = StateNotifierProvider<V3TaskController, V3TaskState>(
  (ref) => V3TaskController(),
);
