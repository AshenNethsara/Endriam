import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Offline-first discreet local notification service.
///
/// Privacy rules:
/// - Always sets `NotificationVisibility.private` so lock screens never reveal details.
/// - Uses generic wording by default and never exposes quit-habit names.
/// - Uses `inexactAllowWhileIdle` so no `SCHEDULE_EXACT_ALARM` permission is required.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String defaultDiscreetTitle = 'Endriam Check-In';
  static const String defaultDiscreetBody = 'Take a quiet moment to review your plan for today.';

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);
    _initialized = true;
  }

  /// Deterministic positive notification ID derived from a task ID.
  static int notificationIdForTask(String taskId) {
    var hash = 0;
    for (final unit in taskId.codeUnits) {
      hash = ((hash * 31) + unit) & 0x3fffffff;
    }
    return 10000 + (hash % 50000);
  }

  Future<void> scheduleDailyReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    if (!_initialized) await init();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'endriam_reminders',
        'Endriam Reminders',
        channelDescription: 'Discreet daily check-in reminders',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        visibility: NotificationVisibility.private,
      ),
    );
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Schedules a discreet daily reminder for a task using `HH:mm`.
  /// Never includes the task title in the notification text.
  Future<void> scheduleDiscreetTaskReminder({
    required String taskId,
    required String reminderTime,
    String title = defaultDiscreetTitle,
    String body = defaultDiscreetBody,
  }) async {
    final parts = reminderTime.split(':');
    if (parts.length != 2) return;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return;
    }
    await scheduleDailyReminder(
      id: notificationIdForTask(taskId),
      title: title,
      body: body,
      hour: hour,
      minute: minute,
    );
  }

  Future<void> cancelTaskReminder(String taskId) => cancel(notificationIdForTask(taskId));

  Future<void> schedulePreRiskShield({required int peakHour}) async {
    final shieldHour = (peakHour + 23) % 24;
    await scheduleDailyReminder(
      id: 9001,
      title: defaultDiscreetTitle,
      body: defaultDiscreetBody,
      hour: shieldHour,
      minute: 30,
    );
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }
}
