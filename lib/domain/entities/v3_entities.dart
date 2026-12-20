import 'dart:convert';

/// Canonical calendar date helper (`YYYY-MM-DD`) using timezone/DST-safe UTC day math.
class CalendarDateKey {
  CalendarDateKey._();

  static String fromDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses `YYYY-MM-DD` into a pure UTC midnight DateTime for DST-safe arithmetic.
  static DateTime toUtcMidnight(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid date key: $dateKey');
    }
    return DateTime.utc(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String addDays(String dateKey, int days) {
    final utc = toUtcMidnight(dateKey).add(Duration(days: days));
    return fromDate(utc);
  }

  static int daysBetween(String startKey, String endKey) {
    final a = toUtcMidnight(startKey);
    final b = toUtcMidnight(endKey);
    return b.difference(a).inDays;
  }

  /// ISO weekday: 1 = Monday .. 7 = Sunday.
  static int weekdayOf(String dateKey) => toUtcMidnight(dateKey).weekday;
}

enum TaskType { habit, daily, todo, quitTimer }

enum HabitPolarity { positive, negative, both }

enum ScheduleType { daily, weekdays, everyNDays }

enum CompletionKind {
  complete,
  positiveTap,
  negativeTap,
  minorLapse,
  fullReset,
  missed,
}

enum ReviewOutcome { clean, lapse, reset }

enum ReviewDifficulty { easy, hard }

enum AvatarStage { seed, sprout, sapling, youngTree, strongTree }

class DailySchedule {
  final ScheduleType type;

  /// ISO weekdays (1=Mon .. 7=Sun). Used when [type] == [ScheduleType.weekdays].
  final Set<int> weekdays;

  /// Interval in days (>= 1). Used when [type] == [ScheduleType.everyNDays].
  final int intervalDays;

  /// Anchor date (`YYYY-MM-DD`) for [ScheduleType.everyNDays].
  final String? anchorDateKey;

  const DailySchedule({
    this.type = ScheduleType.daily,
    this.weekdays = const {1, 2, 3, 4, 5, 6, 7},
    this.intervalDays = 1,
    this.anchorDateKey,
  });

  const DailySchedule.everyDay()
      : type = ScheduleType.daily,
        weekdays = const {1, 2, 3, 4, 5, 6, 7},
        intervalDays = 1,
        anchorDateKey = null;

  factory DailySchedule.onWeekdays(Set<int> days) {
    final cleaned = days.where((d) => d >= 1 && d <= 7).toSet();
    return DailySchedule(
      type: ScheduleType.weekdays,
      weekdays: cleaned.isEmpty ? const {1, 2, 3, 4, 5, 6, 7} : cleaned,
    );
  }

  factory DailySchedule.everyNDays(int n, {required String anchorDateKey}) {
    return DailySchedule(
      type: ScheduleType.everyNDays,
      intervalDays: n < 1 ? 1 : n,
      anchorDateKey: anchorDateKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'weekdays': weekdays.toList()..sort(),
        'intervalDays': intervalDays,
        'anchorDateKey': anchorDateKey,
      };

  factory DailySchedule.fromJson(Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? 'daily';
    final type = ScheduleType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => ScheduleType.daily,
    );
    final rawDays = (map['weekdays'] as List?)?.whereType<num>().map((e) => e.toInt()).toSet() ??
        const {1, 2, 3, 4, 5, 6, 7};
    final interval = (map['intervalDays'] as num?)?.toInt() ?? 1;
    return DailySchedule(
      type: type,
      weekdays: rawDays.isEmpty ? const {1, 2, 3, 4, 5, 6, 7} : rawDays,
      intervalDays: interval < 1 ? 1 : interval,
      anchorDateKey: map['anchorDateKey'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  static DailySchedule decode(String? raw) {
    if (raw == null || raw.isEmpty) return const DailySchedule.everyDay();
    try {
      return DailySchedule.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const DailySchedule.everyDay();
    }
  }
}

class ChecklistItem {
  final String id;
  final String title;
  final bool done;

  const ChecklistItem({
    required this.id,
    required this.title,
    this.done = false,
  });

  ChecklistItem copyWith({String? title, bool? done}) => ChecklistItem(
        id: id,
        title: title ?? this.title,
        done: done ?? this.done,
      );

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done};

  factory ChecklistItem.fromJson(Map<String, dynamic> m) => ChecklistItem(
        id: m['id'] as String? ?? '',
        title: m['title'] as String? ?? '',
        done: m['done'] == true || m['done'] == 1,
      );

  static String encodeList(List<ChecklistItem> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<ChecklistItem> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => ChecklistItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      return const [];
    }
  }
}

class EndriamTask {
  final String id;
  final TaskType type;
  final String title;
  final String notes;
  final List<String> tags;
  final HabitPolarity polarity;
  final DailySchedule schedule;
  final List<ChecklistItem> checklist;
  final String? dueDateKey;
  final String? reminderTime; // "HH:mm"
  final int? quitStartMs;
  final double dailySavingsRate;
  final String savingsUnitLabel;
  final bool done; // For To-Dos
  final bool archived;
  final int createdAtMs;
  final int updatedAtMs;

  const EndriamTask({
    required this.id,
    required this.type,
    required this.title,
    this.notes = '',
    this.tags = const [],
    this.polarity = HabitPolarity.positive,
    this.schedule = const DailySchedule.everyDay(),
    this.checklist = const [],
    this.dueDateKey,
    this.reminderTime,
    this.quitStartMs,
    this.dailySavingsRate = 0.0,
    this.savingsUnitLabel = '',
    this.done = false,
    this.archived = false,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  EndriamTask copyWith({
    String? title,
    String? notes,
    List<String>? tags,
    HabitPolarity? polarity,
    DailySchedule? schedule,
    List<ChecklistItem>? checklist,
    String? dueDateKey,
    bool clearDueDate = false,
    String? reminderTime,
    bool clearReminder = false,
    int? quitStartMs,
    double? dailySavingsRate,
    String? savingsUnitLabel,
    bool? done,
    bool? archived,
    int? updatedAtMs,
  }) =>
      EndriamTask(
        id: id,
        type: type,
        title: title ?? this.title,
        notes: notes ?? this.notes,
        tags: tags ?? this.tags,
        polarity: polarity ?? this.polarity,
        schedule: schedule ?? this.schedule,
        checklist: checklist ?? this.checklist,
        dueDateKey: clearDueDate ? null : (dueDateKey ?? this.dueDateKey),
        reminderTime: clearReminder ? null : (reminderTime ?? this.reminderTime),
        quitStartMs: quitStartMs ?? this.quitStartMs,
        dailySavingsRate: dailySavingsRate ?? this.dailySavingsRate,
        savingsUnitLabel: savingsUnitLabel ?? this.savingsUnitLabel,
        done: done ?? this.done,
        archived: archived ?? this.archived,
        createdAtMs: createdAtMs,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'type': type.name,
        'title': title,
        'notes': notes,
        'tags': jsonEncode(tags),
        'polarity': polarity.name,
        'schedule_json': schedule.encode(),
        'checklist_json': ChecklistItem.encodeList(checklist),
        'due_date_key': dueDateKey,
        'reminder_time': reminderTime,
        'quit_start_ms': quitStartMs,
        'daily_savings_rate': dailySavingsRate,
        'savings_unit_label': savingsUnitLabel,
        'done': done ? 1 : 0,
        'archived': archived ? 1 : 0,
        'created_at_ms': createdAtMs,
        'updated_at_ms': updatedAtMs,
      };

  factory EndriamTask.fromDbMap(Map<String, Object?> m) {
    List<String> parsedTags = const [];
    final rawTags = m['tags'] as String?;
    if (rawTags != null && rawTags.isNotEmpty) {
      try {
        parsedTags = (jsonDecode(rawTags) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }
    return EndriamTask(
      id: m['id'] as String,
      type: TaskType.values.firstWhere(
        (e) => e.name == (m['type'] as String? ?? 'daily'),
        orElse: () => TaskType.daily,
      ),
      title: m['title'] as String? ?? '',
      notes: m['notes'] as String? ?? '',
      tags: parsedTags,
      polarity: HabitPolarity.values.firstWhere(
        (e) => e.name == (m['polarity'] as String? ?? 'positive'),
        orElse: () => HabitPolarity.positive,
      ),
      schedule: DailySchedule.decode(m['schedule_json'] as String?),
      checklist: ChecklistItem.decodeList(m['checklist_json'] as String?),
      dueDateKey: m['due_date_key'] as String?,
      reminderTime: m['reminder_time'] as String?,
      quitStartMs: (m['quit_start_ms'] as num?)?.toInt(),
      dailySavingsRate: (m['daily_savings_rate'] as num?)?.toDouble() ?? 0.0,
      savingsUnitLabel: m['savings_unit_label'] as String? ?? '',
      done: (m['done'] as num?)?.toInt() == 1,
      archived: (m['archived'] as num?)?.toInt() == 1,
      createdAtMs: (m['created_at_ms'] as num?)?.toInt() ?? 0,
      updatedAtMs: (m['updated_at_ms'] as num?)?.toInt() ?? 0,
    );
  }
}

class TaskCompletion {
  final String id;
  final String taskId;
  final String dateKey;
  final CompletionKind kind;
  final int deltaCoins;
  final String note;
  final int timestampMs;

  const TaskCompletion({
    required this.id,
    required this.taskId,
    required this.dateKey,
    required this.kind,
    this.deltaCoins = 0,
    this.note = '',
    required this.timestampMs,
  });

  Map<String, Object?> toDbMap() => {
        'id': id,
        'task_id': taskId,
        'date_key': dateKey,
        'kind': kind.name,
        'delta_coins': deltaCoins,
        'note': note,
        'timestamp_ms': timestampMs,
      };

  factory TaskCompletion.fromDbMap(Map<String, Object?> m) => TaskCompletion(
        id: m['id'] as String,
        taskId: m['task_id'] as String,
        dateKey: m['date_key'] as String,
        kind: CompletionKind.values.firstWhere(
          (e) => e.name == (m['kind'] as String? ?? 'complete'),
          orElse: () => CompletionKind.complete,
        ),
        deltaCoins: (m['delta_coins'] as num?)?.toInt() ?? 0,
        note: m['note'] as String? ?? '',
        timestampMs: (m['timestamp_ms'] as num?)?.toInt() ?? 0,
      );
}

class CoinLedgerEntry {
  final String id;
  final int amount;
  final String reason;
  final String? referenceId;
  final int timestampMs;

  const CoinLedgerEntry({
    required this.id,
    required this.amount,
    required this.reason,
    this.referenceId,
    required this.timestampMs,
  });

  Map<String, Object?> toDbMap() => {
        'id': id,
        'amount': amount,
        'reason': reason,
        'reference_id': referenceId,
        'timestamp_ms': timestampMs,
      };

  factory CoinLedgerEntry.fromDbMap(Map<String, Object?> m) => CoinLedgerEntry(
        id: m['id'] as String,
        amount: (m['amount'] as num?)?.toInt() ?? 0,
        reason: m['reason'] as String? ?? '',
        referenceId: m['reference_id'] as String?,
        timestampMs: (m['timestamp_ms'] as num?)?.toInt() ?? 0,
      );
}

class PersonalReason {
  final String id;
  final String text;
  final int sortOrder;
  final int createdAtMs;

  const PersonalReason({
    required this.id,
    required this.text,
    required this.sortOrder,
    required this.createdAtMs,
  });

  PersonalReason copyWith({String? text, int? sortOrder}) => PersonalReason(
        id: id,
        text: text ?? this.text,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAtMs: createdAtMs,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'text': text,
        'sort_order': sortOrder,
        'created_at_ms': createdAtMs,
      };

  factory PersonalReason.fromDbMap(Map<String, Object?> m) => PersonalReason(
        id: m['id'] as String,
        text: m['text'] as String? ?? '',
        sortOrder: (m['sort_order'] as num?)?.toInt() ?? 0,
        createdAtMs: (m['created_at_ms'] as num?)?.toInt() ?? 0,
      );
}

class EveningReview {
  final String dateKey;
  final ReviewOutcome outcome;
  final ReviewDifficulty difficulty;
  final String note;
  final int timestampMs;

  const EveningReview({
    required this.dateKey,
    required this.outcome,
    required this.difficulty,
    this.note = '',
    required this.timestampMs,
  });

  Map<String, Object?> toDbMap() => {
        'date_key': dateKey,
        'outcome': outcome.name,
        'difficulty': difficulty.name,
        'note': note,
        'timestamp_ms': timestampMs,
      };

  factory EveningReview.fromDbMap(Map<String, Object?> m) => EveningReview(
        dateKey: m['date_key'] as String,
        outcome: ReviewOutcome.values.firstWhere(
          (e) => e.name == (m['outcome'] as String? ?? 'clean'),
          orElse: () => ReviewOutcome.clean,
        ),
        difficulty: ReviewDifficulty.values.firstWhere(
          (e) => e.name == (m['difficulty'] as String? ?? 'easy'),
          orElse: () => ReviewDifficulty.easy,
        ),
        note: m['note'] as String? ?? '',
        timestampMs: (m['timestamp_ms'] as num?)?.toInt() ?? 0,
      );
}

class UrgeLog {
  final String id;
  final String? taskId;
  final String triggerNote;
  final String? rescueTaskId;
  final bool breathingCompleted;
  final int timestampMs;

  const UrgeLog({
    required this.id,
    this.taskId,
    this.triggerNote = '',
    this.rescueTaskId,
    this.breathingCompleted = false,
    required this.timestampMs,
  });

  Map<String, Object?> toDbMap() => {
        'id': id,
        'task_id': taskId,
        'trigger_note': triggerNote,
        'rescue_task_id': rescueTaskId,
        'breathing_completed': breathingCompleted ? 1 : 0,
        'timestamp_ms': timestampMs,
      };

  factory UrgeLog.fromDbMap(Map<String, Object?> m) => UrgeLog(
        id: m['id'] as String,
        taskId: m['task_id'] as String?,
        triggerNote: m['trigger_note'] as String? ?? '',
        rescueTaskId: m['rescue_task_id'] as String?,
        breathingCompleted: (m['breathing_completed'] as num?)?.toInt() == 1,
        timestampMs: (m['timestamp_ms'] as num?)?.toInt() ?? 0,
      );
}

class CoinRulesConfig {
  final int earnPerTask;
  final int penaltyPerMiss;
  final int negativeHabitPenalty;

  const CoinRulesConfig({
    this.earnPerTask = 10,
    this.penaltyPerMiss = 3,
    this.negativeHabitPenalty = 3,
  });

  CoinRulesConfig normalized() => CoinRulesConfig(
        earnPerTask: earnPerTask < 0 ? 0 : earnPerTask,
        penaltyPerMiss: penaltyPerMiss < 0 ? 0 : penaltyPerMiss,
        negativeHabitPenalty: negativeHabitPenalty < 0 ? 0 : negativeHabitPenalty,
      );
}
