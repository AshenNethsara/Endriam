import '../entities/v3_entities.dart';

/// Pure Dart engine for flexible Daily schedules (every day, specific weekdays,
/// or every N days). Uses calendar date keys (`YYYY-MM-DD`) so timezone and
/// daylight-saving changes never shift due dates.
class ScheduleEngine {
  const ScheduleEngine._();

  /// Returns true if a Daily with [schedule] is due on [dateKey] (`YYYY-MM-DD`).
  static bool isDueOn(DailySchedule schedule, String dateKey) {
    switch (schedule.type) {
      case ScheduleType.daily:
        return true;
      case ScheduleType.weekdays:
        final weekday = CalendarDateKey.weekdayOf(dateKey);
        return schedule.weekdays.contains(weekday);
      case ScheduleType.everyNDays:
        final interval = schedule.intervalDays < 1 ? 1 : schedule.intervalDays;
        final anchor = schedule.anchorDateKey;
        if (anchor == null || anchor.isEmpty) return true;
        final diff = CalendarDateKey.daysBetween(anchor, dateKey);
        if (diff < 0) return false;
        return diff % interval == 0;
    }
  }

  /// Convenience overload for a local [DateTime].
  static bool isDueOnDate(DailySchedule schedule, DateTime localDate) =>
      isDueOn(schedule, CalendarDateKey.fromDate(localDate));

  /// Returns all due date keys in the inclusive range `[startKey, endKey]`.
  static List<String> dueDatesInRange(
    DailySchedule schedule,
    String startKey,
    String endKey,
  ) {
    final span = CalendarDateKey.daysBetween(startKey, endKey);
    if (span < 0) return const [];
    final results = <String>[];
    for (var i = 0; i <= span; i++) {
      final key = CalendarDateKey.addDays(startKey, i);
      if (isDueOn(schedule, key)) {
        results.add(key);
      }
    }
    return results;
  }

  /// Finds the next due date key strictly after [afterDateKey] (up to 366 days ahead).
  static String? nextDueAfter(DailySchedule schedule, String afterDateKey) {
    for (var i = 1; i <= 366; i++) {
      final candidate = CalendarDateKey.addDays(afterDateKey, i);
      if (isDueOn(schedule, candidate)) return candidate;
    }
    return null;
  }
}
