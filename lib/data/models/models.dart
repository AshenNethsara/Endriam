import 'dart:convert';
import '../../core/gamification/level_engine.dart';
import '../../core/theme/endriam_theme.dart';

enum HomeLayoutMode { bento, telemetry }
enum PlanStructureMode { standard, withTodos, habitica }
enum HeatmapStyle { grid, dotMatrix, intensityBars, thermalWarm }
enum QuotePersistMode { dailyReset, alwaysFresh, pinLastViewed }
enum DrillType { schulte, goNoGo, nBack, digitSpan }
enum BadgeVisualStyle { foil, enamel, flat, engraved }
enum CompanionTreeStyle { flatModern, lineArt, lowPoly }

class SubStepItem {
  final String text;
  final bool done;

  const SubStepItem({required this.text, this.done = false});

  SubStepItem copyWith({String? text, bool? done}) =>
      SubStepItem(text: text ?? this.text, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'text': text, 'done': done};

  factory SubStepItem.fromJson(Map<String, dynamic> m) => SubStepItem(
        text: (m['text'] ?? '').toString(),
        done: m['done'] == true || m['done'] == 1,
      );

  static String encodeList(List<SubStepItem> list) =>
      list.isEmpty ? '' : jsonEncode(list.map((e) => e.toJson()).toList());

  static List<SubStepItem> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final trimmed = raw.trim();
    if (trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed) as List;
        return decoded
            .map((e) => e is Map<String, dynamic>
                ? SubStepItem.fromJson(e)
                : SubStepItem(text: e.toString()))
            .where((s) => s.text.isNotEmpty)
            .toList();
      } catch (_) {}
    }
    return trimmed
        .split('||')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => SubStepItem(text: s))
        .toList();
  }
}

class HabitItem {
  final String id;
  final String title;
  final String scheduledTime; // HH:mm
  final int baseXp;
  final bool completedToday;
  final int overdueDays;
  final List<SubStepItem> subtasks;
  final bool expanded;

  const HabitItem({
    required this.id,
    required this.title,
    required this.scheduledTime,
    this.baseXp = 15,
    this.completedToday = false,
    this.overdueDays = 0,
    this.subtasks = const [],
    this.expanded = true,
  });

  HabitItem copyWith({
    String? title,
    String? scheduledTime,
    int? baseXp,
    bool? completedToday,
    int? overdueDays,
    List<SubStepItem>? subtasks,
    bool? expanded,
  }) {
    return HabitItem(
      id: id,
      title: title ?? this.title,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      baseXp: baseXp ?? this.baseXp,
      completedToday: completedToday ?? this.completedToday,
      overdueDays: overdueDays ?? this.overdueDays,
      subtasks: subtasks ?? this.subtasks,
      expanded: expanded ?? this.expanded,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'scheduled_time': scheduledTime,
        'base_xp': baseXp,
        'completed_today': completedToday ? 1 : 0,
        'overdue_days': overdueDays,
        'subtasks': SubStepItem.encodeList(subtasks),
      };

  factory HabitItem.fromMap(Map<String, dynamic> m) {
    final subs = SubStepItem.decodeList(m['subtasks'] as String?);
    final done = ((m['completed_today'] as int?) ?? 0) == 1;
    return HabitItem(
      id: m['id'] as String,
      title: m['title'] as String,
      scheduledTime: (m['scheduled_time'] as String?) ?? '08:00',
      baseXp: (m['base_xp'] as int?) ?? 15,
      completedToday: done,
      overdueDays: (m['overdue_days'] as int?) ?? 0,
      subtasks: subs,
      expanded: subs.isNotEmpty && !done,
    );
  }
}

class MilestoneGoal {
  final String id;
  final String title;
  final int currentStep;
  final int targetStep;
  final String unit;
  final List<SubStepItem> milestones;

  const MilestoneGoal({
    required this.id,
    required this.title,
    required this.currentStep,
    required this.targetStep,
    this.unit = 'days',
    this.milestones = const [],
  });

  bool get hasMilestones => milestones.isNotEmpty;

  int get completedMilestones => milestones.where((m) => m.done).length;

  double get progress {
    if (hasMilestones) {
      return (completedMilestones / milestones.length).clamp(0.0, 1.0);
    }
    return targetStep <= 0 ? 0 : (currentStep / targetStep).clamp(0.0, 1.0);
  }

  MilestoneGoal copyWith({
    String? title,
    int? currentStep,
    int? targetStep,
    String? unit,
    List<SubStepItem>? milestones,
  }) =>
      MilestoneGoal(
        id: id,
        title: title ?? this.title,
        currentStep: currentStep ?? this.currentStep,
        targetStep: targetStep ?? this.targetStep,
        unit: unit ?? this.unit,
        milestones: milestones ?? this.milestones,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'current_step': currentStep,
        'target_step': targetStep,
        'unit': unit,
        'milestones': SubStepItem.encodeList(milestones),
      };

  factory MilestoneGoal.fromMap(Map<String, dynamic> m) => MilestoneGoal(
        id: m['id'] as String,
        title: m['title'] as String,
        currentStep: (m['current_step'] as int?) ?? 0,
        targetStep: (m['target_step'] as int?) ?? 10,
        unit: (m['unit'] as String?) ?? 'days',
        milestones: SubStepItem.decodeList(m['milestones'] as String?),
      );
}

class QuickTodo {
  final String id;
  final String title;
  final bool done;

  const QuickTodo({required this.id, required this.title, this.done = false});

  QuickTodo copyWith({String? title, bool? done}) =>
      QuickTodo(id: id, title: title ?? this.title, done: done ?? this.done);

  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'done': done ? 1 : 0};

  factory QuickTodo.fromMap(Map<String, dynamic> m) => QuickTodo(
        id: m['id'] as String,
        title: m['title'] as String,
        done: ((m['done'] as int?) ?? 0) == 1,
      );
}

class SlipEvent {
  final String id;
  final int hourOfDay; // 0..23
  final String triggerNote;
  final int timestampMs;

  const SlipEvent({
    required this.id,
    required this.hourOfDay,
    required this.triggerNote,
    required this.timestampMs,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'hour_of_day': hourOfDay,
        'trigger_note': triggerNote,
        'timestamp_ms': timestampMs,
      };

  factory SlipEvent.fromMap(Map<String, dynamic> m) => SlipEvent(
        id: m['id'] as String,
        hourOfDay: (m['hour_of_day'] as int?) ?? 22,
        triggerNote: (m['trigger_note'] as String?) ?? '',
        timestampMs: (m['timestamp_ms'] as int?) ?? 0,
      );
}

class IfThenRule {
  final String id;
  final String ifTrigger;
  final String thenAction;

  const IfThenRule({required this.id, required this.ifTrigger, required this.thenAction});

  IfThenRule copyWith({String? ifTrigger, String? thenAction}) => IfThenRule(
        id: id,
        ifTrigger: ifTrigger ?? this.ifTrigger,
        thenAction: thenAction ?? this.thenAction,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'if_trigger': ifTrigger,
        'then_action': thenAction,
      };

  factory IfThenRule.fromMap(Map<String, dynamic> m) => IfThenRule(
        id: m['id'] as String,
        ifTrigger: m['if_trigger'] as String,
        thenAction: m['then_action'] as String,
      );
}

class DrillRecord {
  final String id;
  final DrillType drillType;
  final double score;
  final String label;
  final int timestampMs;

  const DrillRecord({
    required this.id,
    required this.drillType,
    required this.score,
    required this.label,
    required this.timestampMs,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'drill_type': drillType.name,
        'score': score,
        'label': label,
        'timestamp_ms': timestampMs,
      };

  factory DrillRecord.fromMap(Map<String, dynamic> m) => DrillRecord(
        id: m['id'] as String,
        drillType: DrillType.values.firstWhere(
          (e) => e.name == m['drill_type'],
          orElse: () => DrillType.schulte,
        ),
        score: (m['score'] as num).toDouble(),
        label: (m['label'] as String?) ?? '',
        timestampMs: (m['timestamp_ms'] as int?) ?? 0,
      );
}


class RescueTask {
  final String id;
  final String title;
  final String duration;
  final int doneCount;
  final int createdAtMs;

  const RescueTask({
    required this.id,
    required this.title,
    this.duration = '',
    this.doneCount = 0,
    this.createdAtMs = 0,
  });

  RescueTask copyWith({String? title, String? duration, int? doneCount}) => RescueTask(
        id: id,
        title: title ?? this.title,
        duration: duration ?? this.duration,
        doneCount: doneCount ?? this.doneCount,
        createdAtMs: createdAtMs,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'duration': duration,
        'done_count': doneCount,
        'created_at_ms': createdAtMs,
      };

  factory RescueTask.fromMap(Map<String, dynamic> m) => RescueTask(
        id: m['id'] as String,
        title: (m['title'] as String?) ?? '',
        duration: (m['duration'] as String?) ?? '',
        doneCount: (m['done_count'] as int?) ?? 0,
        createdAtMs: (m['created_at_ms'] as int?) ?? 0,
      );
}

class MasterQuote {
  final String category;
  final String subtopic;
  final String en;
  final String si;
  final String author;
  final String source;
  final String sourceUrl;

  const MasterQuote({
    required this.category,
    required this.subtopic,
    required this.en,
    required this.si,
    this.author = '',
    this.source = '',
    this.sourceUrl = '',
  });

  String get uniqueKey => '$category||$subtopic||${en.length > 36 ? en.substring(0, 36) : en}';

  factory MasterQuote.fromJson(Map<String, dynamic> m) => MasterQuote(
        category: (m['category'] ?? '').toString().trim(),
        subtopic: (m['subtopic'] ?? '').toString().trim(),
        en: (m['en'] ?? '').toString().trim(),
        si: (m['si'] ?? m['en'] ?? '').toString().trim(),
        author: (m['author'] ?? '').toString().trim(),
        source: (m['source'] ?? '').toString().trim(),
        sourceUrl: (m['source_url'] ?? '').toString().trim(),
      );
}

class QuoteItem {
  final String id;
  final String tradition;
  final String en;
  final String si;

  const QuoteItem({
    required this.id,
    required this.tradition,
    required this.en,
    required this.si,
  });

  factory QuoteItem.fromJson(Map<String, dynamic> m) => QuoteItem(
        id: (m['id'] ?? '').toString(),
        tradition: (m['tradition'] ?? 'Wisdom').toString(),
        en: (m['en'] ?? '').toString(),
        si: (m['si'] ?? m['en'] ?? '').toString(),
      );
}

class SparkItem {
  final String id;
  final String category; // "Social Courage" | "Out of the Box"
  final String en;
  final String si;
  final String author;
  final String source;

  const SparkItem({
    required this.id,
    required this.category,
    required this.en,
    required this.si,
    this.author = '',
    this.source = '',
  });

  /// CRITICAL: sparks_204.json uses "tradition" for category ("Social Courage" / "Out of the Box").
  factory SparkItem.fromJson(Map<String, dynamic> m) => SparkItem(
        id: (m['id'] ?? '').toString(),
        category: (m['category'] ?? m['tradition'] ?? 'Social Courage').toString().trim(),
        en: (m['en'] ?? '').toString(),
        si: (m['si'] ?? m['en'] ?? '').toString(),
        author: (m['author'] ?? '').toString(),
        source: (m['source'] ?? '').toString(),
      );
}

class GuideChapter {
  final String id;
  final String titleEn;
  final String titleSi;
  final String summaryEn;
  final String summarySi;

  const GuideChapter({
    required this.id,
    required this.titleEn,
    required this.titleSi,
    required this.summaryEn,
    required this.summarySi,
  });

  factory GuideChapter.fromJson(Map<String, dynamic> m) => GuideChapter(
        id: (m['id'] ?? '').toString(),
        titleEn: (m['title_en'] ?? m['title'] ?? '').toString(),
        titleSi: (m['title_si'] ?? '').toString(),
        summaryEn: (m['summary_en'] ?? m['body_en'] ?? m['body'] ?? '').toString(),
        summarySi: (m['summary_si'] ?? m['body_si'] ?? m['summary_en'] ?? '').toString(),
      );
}

class RewardShopItem {
  final String id;
  final String title;
  final int coinCost;
  final int redeemed;

  const RewardShopItem({
    required this.id,
    required this.title,
    required this.coinCost,
    this.redeemed = 0,
  });

  RewardShopItem copyWith({String? title, int? coinCost, int? redeemed}) => RewardShopItem(
        id: id,
        title: title ?? this.title,
        coinCost: coinCost ?? this.coinCost,
        redeemed: redeemed ?? this.redeemed,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'coin_cost': coinCost,
        'redeemed': redeemed,
      };

  factory RewardShopItem.fromMap(Map<String, dynamic> m) => RewardShopItem(
        id: m['id'] as String,
        title: m['title'] as String,
        coinCost: (m['coin_cost'] as int?) ?? 50,
        redeemed: (m['redeemed'] as int?) ?? 0,
      );
}

class UserProgress {
  final int level;
  final int xp;
  final int coins;
  final int streakDays;
  final int hp;
  final int questProgress;
  final int questTarget;
  final Set<String> unlockedBadges;

  const UserProgress({
    this.level = 1,
    this.xp = 0,
    this.coins = 0,
    this.streakDays = 0,
    this.hp = 100,
    this.questProgress = 0,
    this.questTarget = 7,
    this.unlockedBadges = const {},
  });

  UserProgress copyWith({
    int? level,
    int? xp,
    int? coins,
    int? streakDays,
    int? hp,
    int? questProgress,
    int? questTarget,
    Set<String>? unlockedBadges,
  }) {
    return UserProgress(
      level: level ?? this.level,
      xp: xp ?? this.xp,
      coins: coins ?? this.coins,
      streakDays: streakDays ?? this.streakDays,
      hp: hp ?? this.hp,
      questProgress: questProgress ?? this.questProgress,
      questTarget: questTarget ?? this.questTarget,
      unlockedBadges: unlockedBadges ?? this.unlockedBadges,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': 1,
        'level': level,
        'xp': xp,
        'coins': coins,
        'streak_days': streakDays,
        'hp': hp,
        'quest_progress': questProgress,
        'quest_target': questTarget,
        'unlocked_badges': unlockedBadges.join(','),
      };

  factory UserProgress.fromMap(Map<String, dynamic> m) => UserProgress(
        level: (m['level'] as int?) ?? 1,
        xp: (m['xp'] as int?) ?? 0,
        coins: (m['coins'] as int?) ?? 0,
        streakDays: (m['streak_days'] as int?) ?? 0,
        hp: (m['hp'] as int?) ?? 100,
        questProgress: (m['quest_progress'] as int?) ?? 0,
        questTarget: (m['quest_target'] as int?) ?? 7,
        unlockedBadges: ((m['unlocked_badges'] as String?) ?? '').isEmpty
            ? const {}
            : (m['unlocked_badges'] as String).split(',').where((e) => e.isNotEmpty).toSet(),
      );
}

class AppSettings {
  final AppThemePreset themePreset;
  final HomeLayoutMode homeLayout;
  final RankVibe rankVibe;
  final BadgeVisualStyle badgeStyle;
  final CompanionTreeStyle companionTreeStyle;
  final RewardMode rewardMode;
  final ShopMode shopMode;
  final MissedDayRule missedRule;
  final SlipRule slipRule;
  final PlanStructureMode planStructure;
  final HeatmapStyle heatmapStyle;
  final QuotePersistMode quotePersist;
  final double englishFontScale; // 0.85 .. 1.40 (default 1.0)
  final double sinhalaFontScale; // 0.95 .. 1.60 (default 1.20)
  final bool weeklyQuests;
  final bool redTaskEnabled;
  final bool restMode;
  final bool showHeatmap;
  final bool showQuotes;
  final bool sinhalaQuotes;
  final bool sparkSinhala;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool preRiskNotif;
  final bool habitNotif;
  final Set<DrillType> enabledDrills;

  const AppSettings({
    this.themePreset = AppThemePreset.obsidian,
    this.homeLayout = HomeLayoutMode.bento,
    this.rankVibe = RankVibe.zen,
    this.badgeStyle = BadgeVisualStyle.engraved,
    this.companionTreeStyle = CompanionTreeStyle.flatModern,
    this.rewardMode = RewardMode.milestone,
    this.shopMode = ShopMode.realLife,
    this.missedRule = MissedDayRule.grace,
    this.slipRule = SlipRule.awareness,
    this.planStructure = PlanStructureMode.standard,
    this.heatmapStyle = HeatmapStyle.grid,
    this.quotePersist = QuotePersistMode.dailyReset,
    this.englishFontScale = 1.0,
    this.sinhalaFontScale = 1.20,
    this.weeklyQuests = true,
    this.redTaskEnabled = true,
    this.restMode = false,
    this.showHeatmap = true,
    this.showQuotes = true,
    this.sinhalaQuotes = true,
    this.sparkSinhala = false,
    this.soundEnabled = true,
    this.hapticsEnabled = false,
    this.preRiskNotif = true,
    this.habitNotif = true,
    this.enabledDrills = const {
      DrillType.schulte,
      DrillType.goNoGo,
      DrillType.nBack,
      DrillType.digitSpan,
    },
  });

  AppSettings copyWith({
    AppThemePreset? themePreset,
    HomeLayoutMode? homeLayout,
    RankVibe? rankVibe,
    BadgeVisualStyle? badgeStyle,
    CompanionTreeStyle? companionTreeStyle,
    RewardMode? rewardMode,
    ShopMode? shopMode,
    MissedDayRule? missedRule,
    SlipRule? slipRule,
    PlanStructureMode? planStructure,
    HeatmapStyle? heatmapStyle,
    QuotePersistMode? quotePersist,
    double? englishFontScale,
    double? sinhalaFontScale,
    bool? weeklyQuests,
    bool? redTaskEnabled,
    bool? restMode,
    bool? showHeatmap,
    bool? showQuotes,
    bool? sinhalaQuotes,
    bool? sparkSinhala,
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? preRiskNotif,
    bool? habitNotif,
    Set<DrillType>? enabledDrills,
  }) {
    return AppSettings(
      themePreset: themePreset ?? this.themePreset,
      homeLayout: homeLayout ?? this.homeLayout,
      rankVibe: rankVibe ?? this.rankVibe,
      badgeStyle: badgeStyle ?? this.badgeStyle,
      companionTreeStyle: companionTreeStyle ?? this.companionTreeStyle,
      rewardMode: rewardMode ?? this.rewardMode,
      shopMode: shopMode ?? this.shopMode,
      missedRule: missedRule ?? this.missedRule,
      slipRule: slipRule ?? this.slipRule,
      planStructure: planStructure ?? this.planStructure,
      heatmapStyle: heatmapStyle ?? this.heatmapStyle,
      quotePersist: quotePersist ?? this.quotePersist,
      englishFontScale: englishFontScale ?? this.englishFontScale,
      sinhalaFontScale: sinhalaFontScale ?? this.sinhalaFontScale,
      weeklyQuests: weeklyQuests ?? this.weeklyQuests,
      redTaskEnabled: redTaskEnabled ?? this.redTaskEnabled,
      restMode: restMode ?? this.restMode,
      showHeatmap: showHeatmap ?? this.showHeatmap,
      showQuotes: showQuotes ?? this.showQuotes,
      sinhalaQuotes: sinhalaQuotes ?? this.sinhalaQuotes,
      sparkSinhala: sparkSinhala ?? this.sparkSinhala,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      preRiskNotif: preRiskNotif ?? this.preRiskNotif,
      habitNotif: habitNotif ?? this.habitNotif,
      enabledDrills: enabledDrills ?? this.enabledDrills,
    );
  }
}
