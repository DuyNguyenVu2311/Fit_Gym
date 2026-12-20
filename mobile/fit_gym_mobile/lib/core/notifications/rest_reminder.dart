import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The next [count] daily times at [hour]:[minute], strictly after [now].
List<DateTime> nextReminderTimes(DateTime now, int hour, int minute, int count) {
  var first = DateTime(now.year, now.month, now.day, hour, minute);
  if (!first.isAfter(now)) first = DateTime(now.year, now.month, now.day + 1, hour, minute);
  return [for (var i = 0; i < count; i++) DateTime(first.year, first.month, first.day + i, hour, minute)];
}

/// Daily local "check-in nghỉ ngơi" reminder. The time lives in SQL (CAI_DAT_HOI_VIEN); this only schedules it on the device.
/// Android and iOS repeat daily; the Windows plugin only schedules one-off toasts, so Windows gets the next 7 days
/// and is rescheduled whenever the app opens.
class RestReminder {
  RestReminder([FlutterLocalNotificationsPlugin? plugin]) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _baseId = 7000;
  static const _windowsDays = 7;
  static const _title = 'Check-in nghỉ ngơi';
  static const _body = 'Ngủ được mấy giờ, còn đau cơ không? Trả lời để buổi tập hôm nay vừa sức.';
  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  bool get _isWindows => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    // The gym and its members are in Vietnam (UTC+7, no daylight saving).
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
        windows: WindowsInitializationSettings(
          appName: 'Fit_Gym',
          appUserModelId: 'FitGym.Member',
          guid: '6f3b0d2e-8c41-4f7a-9a55-2d7e9b1c4a10',
        ),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  /// Replaces any scheduled reminder; [on] false only cancels.
  Future<void> apply({required bool on, required int hour, required int minute}) async {
    if (kIsWeb) return;
    await _init();
    for (var i = 0; i < _windowsDays; i++) {
      await _plugin.cancel(id: _baseId + i);
    }
    if (!on) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails('rest_checkin', 'Check-in nghỉ ngơi',
          channelDescription: 'Nhắc trả lời giờ ngủ, năng lượng, đau cơ mỗi ngày'),
      iOS: DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(),
    );
    final times = nextReminderTimes(DateTime.now(), hour, minute, _isWindows ? _windowsDays : 1);
    for (var i = 0; i < times.length; i++) {
      await _plugin.zonedSchedule(
        id: _baseId + i,
        title: _title,
        body: _body,
        scheduledDate: tz.TZDateTime.from(times[i], tz.local),
        notificationDetails: details,
        // Inexact needs no exact-alarm permission; a few minutes late is fine for a morning check-in.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: _isWindows ? null : DateTimeComponents.time,
      );
    }
  }
}
