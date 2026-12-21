import 'package:flutter/foundation.dart' show compute;
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../core/gamification/level_engine.dart';
import '../core/services/notification_service.dart';
import '../core/services/sensory_service.dart';
import '../core/theme/endriam_theme.dart';
import '../data/db/app_database.dart';
import '../data/models/models.dart';
import '../data/repositories/backup_repository.dart';

const _uuid = Uuid();

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => LocalJsonBackupRepository(AppDatabase.instance),
);

// Navigation & UI coordination providers
final activeTabProvider = StateProvider<int>((ref) => 0); // 0=Today, 1=Plan, 2=Focus, 3=Patterns
final settingsOpenProvider = StateProvider<bool>((ref) => false);

// ---------------- SETTINGS ----------------

class SettingsNotifier extends StateNotifier<AppSettings> {
  bool _hasManualUpdate = false;

  SettingsNotifier({bool autoLoad = true}) : super(const AppSettings()) {
    if (autoLoad) _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (_hasManualUpdate) return;
      final drillStr = p.getString('enabledDrills');
      Set<DrillType> drills = state.enabledDrills;
      if (drillStr != null && drillStr.isNotEmpty) {
        final parsed = drillStr
            .split(',')
            .map((n) => DrillType.values.where((e) => e.name == n).firstOrNull)
            .whereType<DrillType>()
            .toSet();
        if (parsed.isNotEmpty) drills = parsed;
      }

      T safeEnum<T>(List<T> values, int? idx, T fallback) =>
          (idx != null && idx >= 0 && idx < values.length) ? values[idx] : fallback;

      state = state.copyWith(
        themePreset: safeEnum(AppThemePreset.values, p.getInt('themePreset'), AppThemePreset.obsidian),
        homeLayout: safeEnum(HomeLayoutMode.values, p.getInt('homeLayout'), HomeLayoutMode.bento),
        rankVibe: safeEnum(RankVibe.values, p.getInt('rankVibe'), RankVibe.zen),
        badgeStyle: safeEnum(BadgeVisualStyle.values, p.getInt('badgeStyle'), BadgeVisualStyle.engraved),
        companionTreeStyle: (() {
          final byName = p.getString('companionTreeStyleName');
          if (byName != null) {
            for (final v in CompanionTreeStyle.values) {
              if (v.name == byName) return v;
            }
          }
          return safeEnum(CompanionTreeStyle.values, p.getInt('companionTreeStyle'), CompanionTreeStyle.flatModern);
        })(),
        rewardMode: safeEnum(RewardMode.values, p.getInt('rewardMode'), RewardMode.milestone),
        shopMode: safeEnum(ShopMode.values, p.getInt('shopMode'), ShopMode.realLife),
        missedRule: safeEnum(MissedDayRule.values, p.getInt('missedRule'), MissedDayRule.grace),
        slipRule: safeEnum(SlipRule.values, p.getInt('slipRule'), SlipRule.awareness),
        planStructure: safeEnum(PlanStructureMode.values, p.getInt('planStructure'), PlanStructureMode.standard),
        heatmapStyle: safeEnum(HeatmapStyle.values, p.getInt('heatmapStyle'), HeatmapStyle.grid),
        quotePersist: safeEnum(QuotePersistMode.values, p.getInt('quotePersist'), QuotePersistMode.dailyReset),
        englishFontScale: (p.getDouble('englishFontScale') ?? 1.0).clamp(0.85, 1.40),
        sinhalaFontScale: (p.getDouble('sinhalaFontScale') ?? 1.20).clamp(0.95, 1.60),
        weeklyQuests: p.getBool('weeklyQuests') ?? true,
        redTaskEnabled: p.getBool('redTaskEnabled') ?? true,
        restMode: p.getBool('restMode') ?? false,
        showHeatmap: p.getBool('showHeatmap') ?? true,
        showQuotes: p.getBool('showQuotes') ?? true,
        sinhalaQuotes: p.getBool('sinhalaQuotes') ?? true,
        sparkSinhala: p.getBool('sparkSinhala') ?? false,
        soundEnabled: p.getBool('soundEnabled') ?? true,
        hapticsEnabled: p.getBool('hapticsEnabled') ?? false,
        preRiskNotif: p.getBool('preRiskNotif') ?? true,
        habitNotif: p.getBool('habitNotif') ?? true,
        enabledDrills: drills,
      );
    } catch (_) {}
  }

  Future<void> update(AppSettings next) async {
    _hasManualUpdate = true;
    state = next;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('themePreset', next.themePreset.index);
      await p.setInt('homeLayout', next.homeLayout.index);
      await p.setInt('rankVibe', next.rankVibe.index);
      await p.setInt('badgeStyle', next.badgeStyle.index);
      await p.setString('companionTreeStyleName', next.companionTreeStyle.name);
      await p.setInt('companionTreeStyle', next.companionTreeStyle.index);
      await p.setInt('rewardMode', next.rewardMode.index);
      await p.setInt('shopMode', next.shopMode.index);
      await p.setInt('missedRule', next.missedRule.index);
      await p.setInt('slipRule', next.slipRule.index);
      await p.setInt('planStructure', next.planStructure.index);
      await p.setInt('heatmapStyle', next.heatmapStyle.index);
      await p.setInt('quotePersist', next.quotePersist.index);
      await p.setDouble('englishFontScale', next.englishFontScale);
      await p.setDouble('sinhalaFontScale', next.sinhalaFontScale);
      await p.setBool('weeklyQuests', next.weeklyQuests);
      await p.setBool('redTaskEnabled', next.redTaskEnabled);
      await p.setBool('restMode', next.restMode);
      await p.setBool('showHeatmap', next.showHeatmap);
      await p.setBool('showQuotes', next.showQuotes);
      await p.setBool('sinhalaQuotes', next.sinhalaQuotes);
      await p.setBool('sparkSinhala', next.sparkSinhala);
      await p.setBool('soundEnabled', next.soundEnabled);
      await p.setBool('hapticsEnabled', next.hapticsEnabled);
      await p.setBool('preRiskNotif', next.preRiskNotif);
      await p.setBool('habitNotif', next.habitNotif);
      await p.setString('enabledDrills', next.enabledDrills.map((e) => e.name).join(','));
    } catch (_) {}
  }

  /// Enforces minimum 1 active cognitive drill at all times.
  Future<bool> toggleDrill(DrillType drill) async {
    final next = Set<DrillType>.from(state.enabledDrills);
    if (next.contains(drill)) {
      if (next.length <= 1) return false;
      next.remove(drill);
    } else {
      next.add(drill);
    }
    await update(state.copyWith(enabledDrills: next));
    return true;
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier(),
);

// ---------------- QUOTES SHUFFLE HISTORY STACK (208 QUOTES) ----------------

const List<QuoteItem> kFallbackQuotes = [
  QuoteItem(
    id: 'fb_1',
    tradition: 'Buddhism • Dhammapada',
    en: 'Heedfulness is the path to the deathless; heedlessness is the path to decay.',
    si: 'අප්පමාදෝ අමතපදං — අප්‍රමාදය අමෘතයට මඟයි; ප්‍රමාදය පිරිහීමට මඟයි.',
  ),
  QuoteItem(
    id: 'fb_2',
    tradition: 'Stoicism • Marcus Aurelius',
    en: 'You have power over your mind—not outside events. Realize this, and you will find strength.',
    si: 'බාහිර සිදුවීම් මත නොව ඔබේ මනස මත ඔබට පාලනය ඇත. එය අවබෝධ කරගත් විට සැබෑ ශක්තිය ලැබේ.',
  ),
];

class QuotesState {
  final List<QuoteItem> allQuotes;
  final List<int> history;
  final int position;

  const QuotesState({
    this.allQuotes = kFallbackQuotes,
    this.history = const [0],
    this.position = 0,
  });

  QuoteItem? get current =>
      allQuotes.isEmpty ? null : allQuotes[history[position].clamp(0, allQuotes.length - 1)];

  bool get canGoPrev => position > 0;

  QuotesState copyWith({List<QuoteItem>? allQuotes, List<int>? history, int? position}) =>
      QuotesState(
        allQuotes: allQuotes ?? this.allQuotes,
        history: history ?? this.history,
        position: position ?? this.position,
      );
}

class QuotesNotifier extends StateNotifier<QuotesState> {
  final Ref _ref;
  final Random _rng;

  QuotesNotifier(this._ref, {Random? rng, List<QuoteItem>? initialQuotes})
      : _rng = rng ?? Random(),
        super(
          QuotesState(
            allQuotes: initialQuotes ?? kFallbackQuotes,
            history: const [0],
            position: 0,
          ),
        ) {
    if (initialQuotes == null) {
      loadQuotes();
    }
  }

  Future<void> loadQuotes() async {
    try {
      final raw = await rootBundle.loadString('assets/data/quotes_208.json');
      final decoded = (jsonDecode(raw) as List)
          .map((e) => QuoteItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (decoded.isEmpty) return;

      int startIdx = 0;
      try {
        final p = await SharedPreferences.getInstance();
        final persistMode = _ref.read(settingsProvider).quotePersist;
        final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final savedDate = p.getString('quote_saved_date');
        final savedIndex = p.getInt('quote_saved_index');

        switch (persistMode) {
          case QuotePersistMode.dailyReset:
            if (savedDate == todayKey && savedIndex != null && savedIndex < decoded.length) {
              startIdx = savedIndex;
            } else {
              startIdx = _dailySeedIndex(todayKey, decoded.length);
            }
            break;
          case QuotePersistMode.alwaysFresh:
            startIdx = _rng.nextInt(decoded.length);
            break;
          case QuotePersistMode.pinLastViewed:
            startIdx = (savedIndex != null && savedIndex < decoded.length)
                ? savedIndex
                : _dailySeedIndex(todayKey, decoded.length);
            break;
        }
      } catch (_) {}

      state = QuotesState(allQuotes: decoded, history: [startIdx], position: 0);
      await _persistCurrent(startIdx);
    } catch (_) {
      // Keep fallback quotes on error
    }
  }

  int _dailySeedIndex(String dateKey, int length) {
    final hash = dateKey.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
    return hash % length;
  }

  Future<void> _persistCurrent(int index) async {
    try {
      final p = await SharedPreferences.getInstance();
      final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await p.setString('quote_saved_date', todayKey);
      await p.setInt('quote_saved_index', index);
    } catch (_) {}
  }

  void nextQuote() {
    final total = state.allQuotes.length;
    if (total <= 1) return;

    if (state.position < state.history.length - 1) {
      final nextPos = state.position + 1;
      state = state.copyWith(position: nextPos);
      _persistCurrent(state.history[nextPos]);
      return;
    }

    final currentIdx = state.history[state.position];
    final windowSize = min(total - 1, min(30, state.history.length));
    final recent = state.history.sublist(state.history.length - windowSize).toSet();
    var pool = [for (var i = 0; i < total; i++) if (!recent.contains(i)) i];
    if (pool.isEmpty) {
      pool = [for (var i = 0; i < total; i++) if (i != currentIdx) i];
    }
    final picked = pool[_rng.nextInt(pool.length)];
    final updatedHistory = List<int>.from(state.history)..add(picked);
    int nextPos = state.position + 1;
    if (updatedHistory.length > 60) {
      updatedHistory.removeAt(0);
      nextPos = updatedHistory.length - 1;
    }
    state = state.copyWith(history: updatedHistory, position: nextPos);
    _persistCurrent(picked);
  }

  void prevQuote() {
    if (!state.canGoPrev) return;
    final prevPos = state.position - 1;
    state = state.copyWith(position: prevPos);
    _persistCurrent(state.history[prevPos]);
  }
}

final quotesProvider = StateNotifierProvider<QuotesNotifier, QuotesState>(
  (ref) => QuotesNotifier(ref),
);

// ---------------- MINDSET SPARKS (204 CARDS: SOCIAL COURAGE & OUT OF THE BOX) ----------------

const List<SparkItem> kFallbackSparks = [
  SparkItem(
    id: 'sp_fb_1',
    category: 'Social Courage',
    author: 'Eleanor Roosevelt',
    en: 'You gain strength, courage, and confidence by every experience in which you really stop to look fear in the face.',
    si: 'භයට මුහුණ දීමට නතර වන සෑම අත්දැකීමකින්ම ඔබට ශක්තිය, ධෛර්යය සහ ආත්ම විශ්වාසය ලැබේ.',
  ),
  SparkItem(
    id: 'sp_fb_2',
    category: 'Out of the Box',
    author: 'Thomas Edison',
    en: "Hell, there are no rules here — we're trying to accomplish something.",
    si: 'මෙතැන කිසිම නීති රීතියක් නැත—අප උත්සාහ කරන්නේ අලුත් දෙයක් සාර්ථක කරගැනීමටයි.',
  ),
];

class SparksState {
  final List<SparkItem> allSparks;
  final String activeCategory; // 'Social Courage' | 'Out of the Box'
  final List<int> history;
  final int position;

  const SparksState({
    this.allSparks = kFallbackSparks,
    this.activeCategory = 'Social Courage',
    this.history = const [0],
    this.position = 0,
  });

  List<SparkItem> get filtered {
    final list = allSparks.where((s) => s.category == activeCategory).toList();
    return list.isEmpty ? allSparks : list;
  }

  int get courageCount => allSparks.where((s) => s.category == 'Social Courage').length;
  int get outOfBoxCount => allSparks.where((s) => s.category == 'Out of the Box').length;

  SparkItem? get current {
    final f = filtered;
    if (f.isEmpty) return null;
    final idx = history[position.clamp(0, history.length - 1)] % f.length;
    return f[idx];
  }

  bool get canGoPrev => position > 0;

  SparksState copyWith({
    List<SparkItem>? allSparks,
    String? activeCategory,
    List<int>? history,
    int? position,
  }) =>
      SparksState(
        allSparks: allSparks ?? this.allSparks,
        activeCategory: activeCategory ?? this.activeCategory,
        history: history ?? this.history,
        position: position ?? this.position,
      );
}

class SparksNotifier extends StateNotifier<SparksState> {
  final Random _rng;

  SparksNotifier({Random? rng, List<SparkItem>? initialSparks})
      : _rng = rng ?? Random(),
        super(SparksState(allSparks: initialSparks ?? kFallbackSparks)) {
    if (initialSparks == null) {
      loadSparks();
    }
  }

  Future<void> loadSparks() async {
    try {
      final raw = await rootBundle.loadString('assets/data/sparks_204.json');
      final decoded = (jsonDecode(raw) as List)
          .map((e) => SparkItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (decoded.isNotEmpty) {
        state = state.copyWith(allSparks: decoded, history: const [0], position: 0);
      }
    } catch (_) {}
  }

  void switchCategory(String category) {
    if (state.activeCategory == category) return;
    final count = state.allSparks.where((s) => s.category == category).length;
    final startIdx = count > 1 ? _rng.nextInt(count) : 0;
    state = state.copyWith(
      activeCategory: category,
      history: [startIdx],
      position: 0,
    );
  }

  void nextSpark() {
    final f = state.filtered;
    if (f.length <= 1) return;
    if (state.position < state.history.length - 1) {
      state = state.copyWith(position: state.position + 1);
      return;
    }
    final cur = state.history[state.position] % f.length;
    var next = _rng.nextInt(f.length);
    if (next == cur) next = (next + 1) % f.length;
    final hist = List<int>.from(state.history)..add(next);
    var pos = state.position + 1;
    if (hist.length > 80) {
      hist.removeAt(0);
      pos = hist.length - 1;
    }
    state = state.copyWith(history: hist, position: pos);
  }

  void prevSpark() {
    if (!state.canGoPrev) return;
    state = state.copyWith(position: state.position - 1);
  }
}

final sparksProvider = StateNotifierProvider<SparksNotifier, SparksState>(
  (ref) => SparksNotifier(),
);

// ---------------- BILINGUAL PRACTICE GUIDE (4 CHAPTERS) ----------------

final guideChaptersProvider = FutureProvider<List<GuideChapter>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/guide_chapters.json');
  return (jsonDecode(raw) as List)
      .map((e) => GuideChapter.fromJson(e as Map<String, dynamic>))
      .toList();
});


const List<String> kKnowledgeSystems = [
  'Buddhism',
  'Zen',
  'Stoicism',
  'Wisdom',
  'Classical Greek Philosophy & Virtue Ethics',
  'Scientific Method & Rationalism',
  'Pragmatism',
  'Modern Cognitive & Behavioral Psychology',
];

const List<String> kLifeFocuses = [
  'Discipline & Habits',
  'Mind & Self-Control',
  'Social Courage',
  'Out of the Box',
];

List<MasterQuote> _parseMasterQuotesIsolate(String raw) {
  final decoded = jsonDecode(raw) as List;
  return decoded
      .map((e) => MasterQuote.fromJson(e as Map<String, dynamic>))
      .where((q) => q.en.isNotEmpty)
      .toList();
}

final masterQuotesProvider = FutureProvider<List<MasterQuote>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/quotes_master.json');
  return compute(_parseMasterQuotesIsolate, raw);
});

class BookmarkedQuotesNotifier extends StateNotifier<Set<String>> {
  BookmarkedQuotesNotifier() : super(const {}) {
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final list = p.getStringList('bookmarked_master_quotes') ?? const [];
      state = list.toSet();
    } catch (_) {}
  }

  Future<void> toggle(String key) async {
    final next = Set<String>.from(state);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    state = next;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList('bookmarked_master_quotes', next.toList());
    } catch (_) {}
  }
}

final bookmarkedQuotesProvider =
    StateNotifierProvider<BookmarkedQuotesNotifier, Set<String>>(
  (ref) => BookmarkedQuotesNotifier(),
);

// ---------------- MAIN APP DATA STATE ----------------

class EndriamState {
  final bool loading;
  final List<HabitItem> habits;
  final List<MilestoneGoal> goals;
  final List<QuickTodo> todos;
  final List<RescueTask> rescueTasks;
  final List<SlipEvent> slips;
  final List<IfThenRule> ifThenRules;
  final List<DrillRecord> drillRecords;
  final List<RewardShopItem> shopItems;
  final Map<String, double> dailyLogs;
  final List<int> riskByHour;
  final UserProgress progress;

  const EndriamState({
    this.loading = true,
    this.habits = const [],
    this.goals = const [],
    this.todos = const [],
    this.rescueTasks = const [],
    this.slips = const [],
    this.ifThenRules = const [],
    this.drillRecords = const [],
    this.shopItems = const [],
    this.dailyLogs = const {},
    this.riskByHour = const [
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    ],
    this.progress = const UserProgress(),
  });

  double get todayPace => habits.isEmpty
      ? 0
      : habits.where((h) => h.completedToday).length / habits.length;

  int get completedTodayCount => habits.where((h) => h.completedToday).length;

  EndriamState copyWith({
    bool? loading,
    List<HabitItem>? habits,
    List<MilestoneGoal>? goals,
    List<QuickTodo>? todos,
    List<RescueTask>? rescueTasks,
    List<SlipEvent>? slips,
    List<IfThenRule>? ifThenRules,
    List<DrillRecord>? drillRecords,
    List<RewardShopItem>? shopItems,
    Map<String, double>? dailyLogs,
    List<int>? riskByHour,
    UserProgress? progress,
  }) {
    return EndriamState(
      loading: loading ?? this.loading,
      habits: habits ?? this.habits,
      goals: goals ?? this.goals,
      todos: todos ?? this.todos,
      rescueTasks: rescueTasks ?? this.rescueTasks,
      slips: slips ?? this.slips,
      ifThenRules: ifThenRules ?? this.ifThenRules,
      drillRecords: drillRecords ?? this.drillRecords,
      shopItems: shopItems ?? this.shopItems,
      dailyLogs: dailyLogs ?? this.dailyLogs,
      riskByHour: riskByHour ?? this.riskByHour,
      progress: progress ?? this.progress,
    );
  }
}

class EndriamNotifier extends StateNotifier<EndriamState> {
  final Ref _ref;
  final AppDatabase _db = AppDatabase.instance;
  final bool _useDb;
  final Random _rng = Random();

  EndriamNotifier(this._ref, {EndriamState? initialState, bool useDb = true})
      : _useDb = useDb,
        super(initialState ?? const EndriamState()) {
    if (useDb && initialState == null) {
      reloadAll();
    }
  }

  Future<void> reloadAll() async {
    if (!_useDb) return;
    final habits = await _db.getHabits();
    final goals = await _db.getGoals();
    final todos = await _db.getTodos();
    final rescueTasks = await _db.getRescueTasks();
    final slips = await _db.getSlips();
    final rules = await _db.getIfThenRules();
    final drills = await _db.getDrillRecords();
    final shop = await _db.getShopItems();
    final logs = await _db.getDailyLogs();
    final riskByHour = await _db.getHourlyRisk();
    final progress = await _db.getProgress();

    state = EndriamState(
      loading: false,
      habits: habits,
      goals: goals,
      todos: todos,
      rescueTasks: rescueTasks,
      slips: slips,
      ifThenRules: rules,
      drillRecords: drills,
      shopItems: shop,
      dailyLogs: logs,
      riskByHour: riskByHour,
      progress: progress,
    );

    await runDailyRolloverIfNeeded();
  }

  /// Daily Rollover matching HTML v1.4.4 `handleDailyRollover()`:
  /// Resets completedToday & sub-steps on new day, increments overdueDays when not in Rest Mode.
  Future<bool> runDailyRolloverIfNeeded({String? overrideTodayKey}) async {
    try {
      final p = await SharedPreferences.getInstance();
      final today = overrideTodayKey ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
      final lastOpen = p.getString('endriam_last_open_date');
      if (lastOpen == null) {
        await p.setString('endriam_last_open_date', today);
        return false;
      }
      if (lastOpen == today) return false;

      final restMode = _ref.read(settingsProvider).restMode;
      final rolledHabits = <HabitItem>[];
      for (final h in state.habits) {
        final nextOverdue = (!h.completedToday && !restMode) ? h.overdueDays + 1 : h.overdueDays;
        final resetSubs = h.subtasks.map((s) => s.copyWith(done: false)).toList();
        final next = h.copyWith(
          completedToday: false,
          overdueDays: nextOverdue,
          subtasks: resetSubs,
        );
        if (_useDb) await _db.upsertHabit(next);
        rolledHabits.add(next);
      }

      await p.setString('endriam_last_open_date', today);
      state = state.copyWith(habits: rolledHabits);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> _awardXp(int baseXp, {String? unlockBadgeId, bool skipDrops = false}) async {
    final settings = _ref.read(settingsProvider);
    var earned = baseXp;
    var bonusNote = '';
    if (!skipDrops && settings.rewardMode == RewardMode.drops && _rng.nextDouble() < 0.35) {
      earned += 15;
      bonusNote = ' +15 Lucky Drop!';
    }

    final p = state.progress;
    final res = LevelEngine.applyXp(currentLevel: p.level, currentXp: p.xp, deltaXp: earned);
    final badges = Set<String>.from(p.unlockedBadges);
    if (unlockBadgeId != null) badges.add(unlockBadgeId);
    if (p.streakDays >= 14) badges.add('shield_14');

    final coinsDelta = settings.shopMode == ShopMode.xpOnly ? 0 : (earned * 0.8).round();
    final nextQuest = settings.weeklyQuests
        ? min(p.questTarget, p.questProgress + (earned > 0 ? 1 : 0))
        : p.questProgress;

    final updated = p.copyWith(
      level: res.level,
      xp: res.xp,
      coins: max(0, p.coins + coinsDelta),
      questProgress: nextQuest,
      unlockedBadges: badges,
    );
    if (_useDb) await _db.saveProgress(updated);
    state = state.copyWith(progress: updated);
    return '+$earned XP$bonusNote';
  }

  // ---- HABITS CRUD & SUB-STEPS ----
  Future<void> saveHabit({
    String? id,
    required String title,
    required String scheduledTime,
    int baseXp = 15,
    List<SubStepItem> subtasks = const [],
  }) async {
    final existing = id == null ? null : state.habits.where((h) => h.id == id).firstOrNull;
    final item = HabitItem(
      id: id ?? _uuid.v4(),
      title: title.trim(),
      scheduledTime: scheduledTime,
      baseXp: baseXp,
      completedToday: existing?.completedToday ?? false,
      overdueDays: existing?.overdueDays ?? 0,
      subtasks: subtasks,
      expanded: subtasks.isNotEmpty,
    );
    if (_useDb) await _db.upsertHabit(item);
    final updated = id == null
        ? [...state.habits, item]
        : state.habits.map((h) => h.id == id ? item : h).toList();
    state = state.copyWith(habits: updated);

    if (_useDb && _ref.read(settingsProvider).habitNotif) {
      final parts = scheduledTime.split(':');
      if (parts.length == 2) {
        await NotificationService.instance.scheduleDailyReminder(
          id: item.id.hashCode & 0x7fff,
          title: 'Endriam Habit',
          body: item.title,
          hour: int.tryParse(parts[0]) ?? 8,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
    }
  }

  Future<void> deleteHabit(String id) async {
    if (_useDb) await _db.deleteHabit(id);
    state = state.copyWith(habits: state.habits.where((h) => h.id != id).toList());
  }

  void toggleHabitExpanded(String id) {
    state = state.copyWith(
      habits: state.habits
          .map((h) => h.id == id ? h.copyWith(expanded: !h.expanded) : h)
          .toList(),
    );
  }

  Future<String?> toggleHabitSubStep(String habitId, int subIdx) async {
    final target = state.habits.where((h) => h.id == habitId).firstOrNull;
    if (target == null || subIdx < 0 || subIdx >= target.subtasks.length) return null;

    final subs = List<SubStepItem>.from(target.subtasks);
    subs[subIdx] = subs[subIdx].copyWith(done: !subs[subIdx].done);
    final allDone = subs.every((s) => s.done);
    final becameComplete = allDone && !target.completedToday;

    final updatedHabit = target.copyWith(
      subtasks: subs,
      completedToday: allDone,
      overdueDays: becameComplete ? 0 : target.overdueDays,
    );
    if (_useDb) await _db.upsertHabit(updatedHabit);

    final updatedList = state.habits.map((h) => h.id == habitId ? updatedHabit : h).toList();
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final ratio = updatedList.isEmpty
        ? 0.0
        : updatedList.where((h) => h.completedToday).length / updatedList.length;
    if (_useDb) await _db.upsertDailyLog(todayKey, ratio);

    state = state.copyWith(
      habits: updatedList,
      dailyLogs: Map<String, double>.from(state.dailyLogs)..[todayKey] = ratio,
    );

    if (becameComplete) {
      final settings = _ref.read(settingsProvider);
      final isRed = settings.redTaskEnabled && target.overdueDays >= 2;
      final earned = isRed ? (target.baseXp * 1.5).round() : target.baseXp;
      var msg = await _awardXp(earned, unlockBadgeId: isRed ? 'red_slayer' : null);
      if (settings.rewardMode == RewardMode.milestone &&
          updatedList.isNotEmpty &&
          updatedList.every((h) => h.completedToday)) {
        await _awardXp(25, skipDrops: true);
        msg = '$msg • +25 XP 100% Day Bonus!';
      }
      return isRed ? '$msg (Red-Task +50%)' : '$msg (All Sub-Steps Complete)';
    }
    return null;
  }

  Future<String?> toggleHabit(String id) async {
    final settings = _ref.read(settingsProvider);
    final target = state.habits.where((h) => h.id == id).firstOrNull;
    if (target == null) return null;

    final nowDone = !target.completedToday;
    final syncedSubs = target.subtasks.map((s) => s.copyWith(done: nowDone)).toList();
    final updatedHabit = target.copyWith(
      completedToday: nowDone,
      overdueDays: nowDone ? 0 : target.overdueDays,
      subtasks: syncedSubs,
    );
    if (_useDb) await _db.upsertHabit(updatedHabit);

    final updatedList = state.habits.map((h) => h.id == id ? updatedHabit : h).toList();
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final ratio = updatedList.isEmpty
        ? 0.0
        : updatedList.where((h) => h.completedToday).length / updatedList.length;
    if (_useDb) await _db.upsertDailyLog(todayKey, ratio);

    final updatedLogs = Map<String, double>.from(state.dailyLogs)..[todayKey] = ratio;
    state = state.copyWith(habits: updatedList, dailyLogs: updatedLogs);

    if (nowDone) {
      await SensoryService.success(
        hapticsEnabled: settings.hapticsEnabled,
        soundEnabled: settings.soundEnabled,
      );
      final isRed = settings.redTaskEnabled && target.overdueDays >= 2;
      final earned = isRed ? (target.baseXp * 1.5).round() : target.baseXp;
      final newStreak = state.progress.streakDays == 0 ? 1 : state.progress.streakDays;
      final streakProgress = state.progress.copyWith(streakDays: newStreak);
      if (_useDb) await _db.saveProgress(streakProgress);
      state = state.copyWith(progress: streakProgress);

      var msg = await _awardXp(earned, unlockBadgeId: isRed ? 'red_slayer' : null);
      if (settings.rewardMode == RewardMode.milestone &&
          updatedList.isNotEmpty &&
          updatedList.every((h) => h.completedToday)) {
        await _awardXp(25, skipDrops: true);
        msg = '$msg • +25 XP 100% Day Bonus!';
      }
      return isRed ? '$msg (Red-Task +50%)' : msg;
    }
    return null;
  }

  // ---- GOALS CRUD & INTERACTIVE MILESTONES ----
  Future<void> saveGoal({
    String? id,
    required String title,
    required int currentStep,
    required int targetStep,
    required String unit,
  }) async {
    final existing = id == null ? null : state.goals.where((g) => g.id == id).firstOrNull;
    final g = MilestoneGoal(
      id: id ?? _uuid.v4(),
      title: title.trim(),
      currentStep: currentStep,
      targetStep: max(1, targetStep),
      unit: unit.trim().isEmpty ? 'days' : unit.trim(),
      milestones: existing?.milestones ?? const [],
    );
    if (_useDb) await _db.upsertGoal(g);
    final list = id == null
        ? [...state.goals, g]
        : state.goals.map((x) => x.id == id ? g : x).toList();
    state = state.copyWith(goals: list);
  }

  Future<void> incrementGoal(String id) async {
    final target = state.goals.where((g) => g.id == id).firstOrNull;
    if (target == null || target.currentStep >= target.targetStep) return;
    final next = target.copyWith(currentStep: target.currentStep + 1);
    if (_useDb) await _db.upsertGoal(next);
    state = state.copyWith(goals: state.goals.map((g) => g.id == id ? next : g).toList());
    await _awardXp(15);
  }

  Future<void> addGoalMilestone(String goalId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final target = state.goals.where((g) => g.id == goalId).firstOrNull;
    if (target == null) return;
    final nextMs = [...target.milestones, SubStepItem(text: clean)];
    final next = target.copyWith(
      milestones: nextMs,
      currentStep: nextMs.where((m) => m.done).length,
      targetStep: nextMs.length,
    );
    if (_useDb) await _db.upsertGoal(next);
    state = state.copyWith(goals: state.goals.map((g) => g.id == goalId ? next : g).toList());
  }

  Future<void> toggleGoalMilestone(String goalId, int index) async {
    final target = state.goals.where((g) => g.id == goalId).firstOrNull;
    if (target == null || index < 0 || index >= target.milestones.length) return;
    final nextMs = List<SubStepItem>.from(target.milestones);
    final nowDone = !nextMs[index].done;
    nextMs[index] = nextMs[index].copyWith(done: nowDone);
    final next = target.copyWith(
      milestones: nextMs,
      currentStep: nextMs.where((m) => m.done).length,
      targetStep: nextMs.length,
    );
    if (_useDb) await _db.upsertGoal(next);
    state = state.copyWith(goals: state.goals.map((g) => g.id == goalId ? next : g).toList());
    if (nowDone) await _awardXp(10);
  }

  Future<void> deleteGoalMilestone(String goalId, int index) async {
    final target = state.goals.where((g) => g.id == goalId).firstOrNull;
    if (target == null || index < 0 || index >= target.milestones.length) return;
    final nextMs = List<SubStepItem>.from(target.milestones)..removeAt(index);
    final next = target.copyWith(
      milestones: nextMs,
      currentStep: nextMs.isEmpty ? target.currentStep : nextMs.where((m) => m.done).length,
      targetStep: nextMs.isEmpty ? max(1, target.targetStep) : nextMs.length,
    );
    if (_useDb) await _db.upsertGoal(next);
    state = state.copyWith(goals: state.goals.map((g) => g.id == goalId ? next : g).toList());
  }

  Future<void> deleteGoal(String id) async {
    if (_useDb) await _db.deleteGoal(id);
    state = state.copyWith(goals: state.goals.where((g) => g.id != id).toList());
  }

  // ---- TODOS CRUD ----
  Future<void> saveTodo({String? id, required String title}) async {
    final existing = id == null ? null : state.todos.where((t) => t.id == id).firstOrNull;
    final t = QuickTodo(id: id ?? _uuid.v4(), title: title.trim(), done: existing?.done ?? false);
    if (_useDb) await _db.upsertTodo(t);
    final list = id == null
        ? [...state.todos, t]
        : state.todos.map((x) => x.id == id ? t : x).toList();
    state = state.copyWith(todos: list);
  }

  Future<void> toggleTodo(String id) async {
    final target = state.todos.where((t) => t.id == id).firstOrNull;
    if (target == null) return;
    final next = target.copyWith(done: !target.done);
    if (_useDb) await _db.upsertTodo(next);
    state = state.copyWith(todos: state.todos.map((t) => t.id == id ? next : t).toList());
    if (next.done) await _awardXp(15);
  }

  Future<void> deleteTodo(String id) async {
    if (_useDb) await _db.deleteTodo(id);
    state = state.copyWith(todos: state.todos.where((t) => t.id != id).toList());
  }

  // ---- 24H RISK RADAR, SLIPS & IF-THEN COUNTER-MOVES ----
  Future<void> adjustHourRisk(int hour, int delta) async {
    final h = hour.clamp(0, 23);
    final nextList = List<int>.from(state.riskByHour);
    final nextVal = (nextList[h] + delta).clamp(0, 10);
    if (nextVal == nextList[h]) return;
    nextList[h] = nextVal;
    if (_useDb) await _db.setHourRisk(h, nextVal);
    state = state.copyWith(riskByHour: nextList);
  }

  Future<String> logSlip({required int hourOfDay, String triggerNote = ''}) async {
    final hr = hourOfDay.clamp(0, 23);
    final s = SlipEvent(
      id: _uuid.v4(),
      hourOfDay: hr,
      triggerNote: triggerNote.trim(),
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_useDb) await _db.insertSlip(s);
    await adjustHourRisk(hr, 2);
    state = state.copyWith(slips: [s, ...state.slips]);

    final settings = _ref.read(settingsProvider);
    if (_useDb && settings.preRiskNotif) {
      await NotificationService.instance.schedulePreRiskShield(peakHour: hr);
    }

    switch (settings.slipRule) {
      case SlipRule.awareness:
        await _awardXp(10);
        return 'Slip logged • +10 Awareness XP';
      case SlipRule.reset:
        final next = state.progress.copyWith(streakDays: 0);
        if (_useDb) await _db.saveProgress(next);
        state = state.copyWith(progress: next);
        return 'Slip logged • Shield Grace reflection ready';
      case SlipRule.hp:
        final next = state.progress.copyWith(hp: max(0, state.progress.hp - 15));
        if (_useDb) await _db.saveProgress(next);
        state = state.copyWith(progress: next);
        return 'Slip logged • -15 HP';
    }
  }

  Future<void> saveIfThenRule({
    String? id,
    required String ifTrigger,
    required String thenAction,
  }) async {
    final rule = IfThenRule(
      id: id ?? _uuid.v4(),
      ifTrigger: ifTrigger.trim(),
      thenAction: thenAction.trim(),
    );
    if (_useDb) await _db.upsertIfThenRule(rule);
    final list = id == null
        ? [...state.ifThenRules, rule]
        : state.ifThenRules.map((x) => x.id == id ? rule : x).toList();
    state = state.copyWith(ifThenRules: list);
  }

  Future<void> deleteIfThenRule(String id) async {
    if (_useDb) await _db.deleteIfThenRule(id);
    state = state.copyWith(ifThenRules: state.ifThenRules.where((x) => x.id != id).toList());
  }


  Future<void> addRescueTask(String title, {String duration = ''}) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final task = RescueTask(
      id: _uuid.v4(),
      title: clean,
      duration: duration.trim(),
      doneCount: 0,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_useDb) await _db.upsertRescueTask(task);
    state = state.copyWith(rescueTasks: [task, ...state.rescueTasks]);
  }

  Future<void> updateRescueTask(RescueTask updated) async {
    final clean = updated.title.trim();
    if (clean.isEmpty) return;
    final next = updated.copyWith(title: clean);
    if (_useDb) await _db.upsertRescueTask(next);
    state = state.copyWith(
      rescueTasks: state.rescueTasks.map((t) => t.id == next.id ? next : t).toList(),
    );
  }

  Future<void> completeRescueTask(String id) async {
    final idx = state.rescueTasks.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final current = state.rescueTasks[idx];
    final next = current.copyWith(doneCount: current.doneCount + 1);
    if (_useDb) await _db.upsertRescueTask(next);
    final list = [...state.rescueTasks];
    list[idx] = next;
    state = state.copyWith(rescueTasks: list);
    final s = _ref.read(settingsProvider);
    await SensoryService.success(soundEnabled: s.soundEnabled, hapticsEnabled: s.hapticsEnabled);
  }

  Future<void> deleteRescueTask(String id) async {
    if (_useDb) await _db.deleteRescueTask(id);
    state = state.copyWith(
      rescueTasks: state.rescueTasks.where((t) => t.id != id).toList(),
    );
  }

  // ---- COGNITIVE DRILLS ----
  Future<bool> recordDrillResult({
    required DrillType drillType,
    required double score,
    required String label,
    required bool lowerIsBetter,
  }) async {
    final previous = state.drillRecords.where((r) => r.drillType == drillType).toList();
    final isPb = previous.isEmpty ||
        (lowerIsBetter
            ? score < previous.map((e) => e.score).reduce(min)
            : score > previous.map((e) => e.score).reduce(max));

    final rec = DrillRecord(
      id: _uuid.v4(),
      drillType: drillType,
      score: score,
      label: label,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_useDb) await _db.insertDrillRecord(rec);
    state = state.copyWith(drillRecords: [rec, ...state.drillRecords]);

    final badge = switch (drillType) {
      DrillType.schulte => 'laser_eye',
      DrillType.goNoGo => 'iron_brake',
      DrillType.nBack => 'working_mind',
      DrillType.digitSpan => 'deep_span',
    };
    await _awardXp(isPb ? 35 : 20, unlockBadgeId: isPb ? badge : null);
    return isPb;
  }

  // ---- REWARD SHOP ----
  Future<void> addShopItem(String title, int cost) async {
    final item = RewardShopItem(id: _uuid.v4(), title: title.trim(), coinCost: max(10, cost));
    if (_useDb) await _db.upsertShopItem(item);
    state = state.copyWith(shopItems: [...state.shopItems, item]);
  }

  Future<bool> redeemShopItem(RewardShopItem item) async {
    if (state.progress.coins < item.coinCost) return false;
    final nextProg = state.progress.copyWith(coins: state.progress.coins - item.coinCost);
    final nextItem = item.copyWith(redeemed: item.redeemed + 1);
    if (_useDb) {
      await _db.saveProgress(nextProg);
      await _db.upsertShopItem(nextItem);
    }
    state = state.copyWith(
      progress: nextProg,
      shopItems: state.shopItems.map((x) => x.id == item.id ? nextItem : x).toList(),
    );
    return true;
  }

  Future<void> deleteShopItem(String id) async {
    if (_useDb) await _db.deleteShopItem(id);
    state = state.copyWith(shopItems: state.shopItems.where((x) => x.id != id).toList());
  }
}

final endriamProvider = StateNotifierProvider<EndriamNotifier, EndriamState>(
  (ref) => EndriamNotifier(ref),
);
