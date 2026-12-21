import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/db/app_database.dart';
import '../data/repositories/v3_recovery_repository.dart';
import '../domain/calculators/savings_calculator.dart';
import '../domain/entities/v3_entities.dart';

class V3RecoveryState {
  final List<PersonalReason> reasons;
  final List<EveningReview> reviews;
  final List<UrgeLog> urgeLogs;
  final bool pledgedToday;
  final String? lastPledgeDateKey;
  final bool recoveryEnabled;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String savingsUnitLabel;
  final double savingsDailyRate;
  final List<SavingsUnitConfig> savingsUnits;
  final bool loading;

  const V3RecoveryState({
    this.reasons = const [],
    this.reviews = const [],
    this.urgeLogs = const [],
    this.pledgedToday = false,
    this.lastPledgeDateKey,
    this.recoveryEnabled = false,
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.savingsUnitLabel = '',
    this.savingsDailyRate = 0.0,
    this.savingsUnits = const [],
    this.loading = false,
  });

  bool isPledgedOn(String dateKey) =>
      lastPledgeDateKey != null ? lastPledgeDateKey == dateKey : pledgedToday;

  V3RecoveryState copyWith({
    List<PersonalReason>? reasons,
    List<EveningReview>? reviews,
    List<UrgeLog>? urgeLogs,
    bool? pledgedToday,
    String? lastPledgeDateKey,
    bool? recoveryEnabled,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? savingsUnitLabel,
    double? savingsDailyRate,
    List<SavingsUnitConfig>? savingsUnits,
    bool? loading,
  }) =>
      V3RecoveryState(
        reasons: reasons ?? this.reasons,
        reviews: reviews ?? this.reviews,
        urgeLogs: urgeLogs ?? this.urgeLogs,
        pledgedToday: pledgedToday ?? this.pledgedToday,
        lastPledgeDateKey: lastPledgeDateKey ?? this.lastPledgeDateKey,
        recoveryEnabled: recoveryEnabled ?? this.recoveryEnabled,
        emergencyContactName: emergencyContactName ?? this.emergencyContactName,
        emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
        savingsUnitLabel: savingsUnitLabel ?? this.savingsUnitLabel,
        savingsDailyRate: savingsDailyRate ?? this.savingsDailyRate,
        savingsUnits: savingsUnits ?? this.savingsUnits,
        loading: loading ?? this.loading,
      );

  List<PersonalReason> get top3Reasons => reasons.take(3).toList();

  EveningReview? reviewForDate(String dateKey) {
    for (final r in reviews) {
      if (r.dateKey == dateKey) return r;
    }
    return null;
  }
}

class V3RecoveryController extends StateNotifier<V3RecoveryState> {
  final V3RecoveryRepository? _repo;
  final AppDatabase? _db;
  final bool _useDb;
  final DateTime Function() _clock;
  final Uuid _uuid = const Uuid();

  V3RecoveryController({
    AppDatabase? db,
    V3RecoveryState? initialState,
    bool useDb = true,
    DateTime Function()? clock,
  })  : _db = useDb ? (db ?? AppDatabase.instance) : null,
        _repo = useDb ? V3RecoveryRepository(db ?? AppDatabase.instance) : null,
        _useDb = useDb,
        _clock = clock ?? DateTime.now,
        super(initialState ?? V3RecoveryState(loading: useDb)) {
    if (_useDb) {
      load();
    }
  }

  String get todayKey => CalendarDateKey.fromDate(_clock());

  Future<void> load() async {
    if (!_useDb || _repo == null || _db == null) return;
    state = state.copyWith(loading: true);
    try {
      final reasons = await _repo.listReasons();
      final reviews = await _repo.listEveningReviews();
      final urges = await _repo.listUrgeLogs();
      final pledged = await _repo.hasPledgedOn(todayKey);
      final cName = await _db.getV3Setting('emergency_contact_name') ?? '';
      final cPhone = await _db.getV3Setting('emergency_contact_phone') ?? '';
      final sUnit = await _db.getV3Setting('savings_unit_label') ?? '';
      final sRateRaw = await _db.getV3Setting('savings_daily_rate') ?? '0';
      final sRate = double.tryParse(sRateRaw) ?? 0.0;
      final unitsJson = await _db.getV3Setting('savings_units_json');
      List<SavingsUnitConfig> units = const [];
      if (unitsJson != null) {
        try {
          final decoded = jsonDecode(unitsJson) as List<dynamic>;
          units = decoded
              .whereType<Map<String, dynamic>>()
              .map(SavingsUnitConfig.fromJson)
              .where((u) => u.dailyRate > 0)
              .toList();
        } catch (_) {}
      } else if (sRate > 0) {
        units = [SavingsUnitConfig(id: 'legacy_default', unitLabel: sUnit, dailyRate: sRate)];
      }
      final recEnabled = (await _db.getV3Setting('recovery_mode_enabled')) == 'true';

      state = state.copyWith(
        reasons: reasons,
        reviews: reviews,
        urgeLogs: urges,
        pledgedToday: pledged,
        lastPledgeDateKey: pledged ? todayKey : null,
        recoveryEnabled: recEnabled,
        emergencyContactName: cName,
        emergencyContactPhone: cPhone,
        savingsUnitLabel: units.isNotEmpty ? units.first.unitLabel : '',
        savingsDailyRate: units.isNotEmpty ? units.first.dailyRate : 0.0,
        savingsUnits: units,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }

  Future<void> setRecoveryEnabled(bool enabled) async {
    state = state.copyWith(recoveryEnabled: enabled);
    if (_useDb && _db != null) {
      await _db.setV3Setting('recovery_mode_enabled', enabled ? 'true' : 'false');
    }
  }

  Future<void> completeMorningPledge() async {
    final nowMs = _clock().millisecondsSinceEpoch;
    final key = todayKey;
    state = state.copyWith(pledgedToday: true, lastPledgeDateKey: key);
    if (_useDb && _repo != null) {
      await _repo.recordPledge(key, nowMs);
    }
  }

  Future<void> saveEveningReview({
    required ReviewOutcome outcome,
    required ReviewDifficulty difficulty,
    String note = '',
    String? dateKey,
  }) async {
    final key = dateKey ?? todayKey;
    final review = EveningReview(
      dateKey: key,
      outcome: outcome,
      difficulty: difficulty,
      note: note.trim(),
      timestampMs: _clock().millisecondsSinceEpoch,
    );
    final filtered = state.reviews.where((r) => r.dateKey != key).toList();
    state = state.copyWith(reviews: [review, ...filtered]);
    if (_useDb && _repo != null) {
      await _repo.saveEveningReview(review);
    }
  }

  Future<void> clearCalendarDay(String dateKey) async {
    state = state.copyWith(
      reviews: state.reviews.where((r) => r.dateKey != dateKey).toList(),
    );
    if (_useDb && _repo != null) {
      await _repo.deleteEveningReview(dateKey);
    }
  }

  Future<void> updateSavingsConfig({
    required String unitLabel,
    required double dailyRate,
  }) async {
    final cleanedUnit = unitLabel.trim();
    final safeRate = dailyRate.isNaN || dailyRate.isInfinite || dailyRate < 0 ? 0.0 : dailyRate;
    final nextUnits = safeRate > 0
        ? [SavingsUnitConfig(id: 'primary', unitLabel: cleanedUnit, dailyRate: safeRate)]
        : const <SavingsUnitConfig>[];
    state = state.copyWith(
      savingsUnitLabel: cleanedUnit,
      savingsDailyRate: safeRate,
      savingsUnits: nextUnits,
    );
    if (_useDb && _db != null) {
      await _db.setV3Setting('savings_unit_label', cleanedUnit);
      await _db.setV3Setting('savings_daily_rate', safeRate.toString());
      await _db.setV3Setting('savings_units_json', jsonEncode(nextUnits.map((u) => u.toJson()).toList()));
    }
  }

  Future<void> saveSavingsUnit({
    String? existingId,
    required String unitLabel,
    required double dailyRate,
  }) async {
    final cleaned = unitLabel.trim();
    final safeRate = dailyRate.isNaN || dailyRate.isInfinite || dailyRate < 0 ? 0.0 : dailyRate;
    if (safeRate <= 0) return;
    final List<SavingsUnitConfig> next;
    if (existingId != null && state.savingsUnits.any((u) => u.id == existingId)) {
      next = state.savingsUnits
          .map((u) => u.id == existingId ? u.copyWith(unitLabel: cleaned, dailyRate: safeRate) : u)
          .toList();
    } else {
      next = [
        ...state.savingsUnits,
        SavingsUnitConfig(id: _uuid.v4(), unitLabel: cleaned, dailyRate: safeRate),
      ];
    }
    final firstLabel = next.isNotEmpty ? next.first.unitLabel : '';
    final firstRate = next.isNotEmpty ? next.first.dailyRate : 0.0;
    state = state.copyWith(
      savingsUnits: next,
      savingsUnitLabel: firstLabel,
      savingsDailyRate: firstRate,
    );
    if (_useDb && _db != null) {
      await _db.setV3Setting('savings_unit_label', firstLabel);
      await _db.setV3Setting('savings_daily_rate', firstRate.toString());
      await _db.setV3Setting('savings_units_json', jsonEncode(next.map((u) => u.toJson()).toList()));
    }
  }

  Future<void> deleteSavingsUnit(String id) async {
    final next = state.savingsUnits.where((u) => u.id != id).toList();
    final firstLabel = next.isNotEmpty ? next.first.unitLabel : '';
    final firstRate = next.isNotEmpty ? next.first.dailyRate : 0.0;
    state = state.copyWith(
      savingsUnits: next,
      savingsUnitLabel: firstLabel,
      savingsDailyRate: firstRate,
    );
    if (_useDb && _db != null) {
      await _db.setV3Setting('savings_unit_label', firstLabel);
      await _db.setV3Setting('savings_daily_rate', firstRate.toString());
      await _db.setV3Setting('savings_units_json', jsonEncode(next.map((u) => u.toJson()).toList()));
    }
  }

  Future<void> logUrge({
    String? taskId,
    String triggerNote = '',
    String? rescueTaskId,
    required bool breathingCompleted,
  }) async {
    final log = UrgeLog(
      id: _uuid.v4(),
      taskId: taskId,
      triggerNote: triggerNote.trim(),
      rescueTaskId: rescueTaskId,
      breathingCompleted: breathingCompleted,
      timestampMs: _clock().millisecondsSinceEpoch,
    );
    state = state.copyWith(urgeLogs: [log, ...state.urgeLogs]);
    if (_useDb && _repo != null) {
      await _repo.logUrge(log);
    }
  }

  Future<void> addOrUpdateReason({String? existingId, required String text}) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final nowMs = _clock().millisecondsSinceEpoch;

    if (existingId != null) {
      final idx = state.reasons.indexWhere((r) => r.id == existingId);
      if (idx >= 0) {
        final updated = state.reasons[idx].copyWith(text: clean);
        final next = [...state.reasons]..[idx] = updated;
        state = state.copyWith(reasons: next);
        if (_useDb && _repo != null) await _repo.saveReason(updated);
        return;
      }
    }

    final created = PersonalReason(
      id: _uuid.v4(),
      text: clean,
      sortOrder: state.reasons.length,
      createdAtMs: nowMs,
    );
    state = state.copyWith(reasons: [...state.reasons, created]);
    if (_useDb && _repo != null) {
      await _repo.saveReason(created);
    }
  }

  Future<void> deleteReason(String id) async {
    final remaining = state.reasons.where((r) => r.id != id).toList();
    final reindexed = <PersonalReason>[];
    for (var i = 0; i < remaining.length; i++) {
      reindexed.add(remaining[i].copyWith(sortOrder: i));
    }
    state = state.copyWith(reasons: reindexed);
    if (_useDb && _repo != null) {
      await _repo.deleteReason(id);
      for (final r in reindexed) {
        await _repo.saveReason(r);
      }
    }
  }

  Future<void> moveReason(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= state.reasons.length) return;
    if (newIndex < 0 || newIndex >= state.reasons.length || oldIndex == newIndex) return;
    final list = [...state.reasons];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    final reindexed = <PersonalReason>[];
    for (var i = 0; i < list.length; i++) {
      reindexed.add(list[i].copyWith(sortOrder: i));
    }
    state = state.copyWith(reasons: reindexed);
    if (_useDb && _repo != null) {
      for (final r in reindexed) {
        await _repo.saveReason(r);
      }
    }
  }

  Future<void> saveEmergencyContact({required String name, required String phone}) async {
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    state = state.copyWith(
      emergencyContactName: cleanName,
      emergencyContactPhone: cleanPhone,
    );
    if (_useDb && _db != null) {
      await _db.setV3Setting('emergency_contact_name', cleanName);
      await _db.setV3Setting('emergency_contact_phone', cleanPhone);
    }
  }
}

final v3RecoveryControllerProvider = StateNotifierProvider<V3RecoveryController, V3RecoveryState>(
  (ref) => V3RecoveryController(),
);
