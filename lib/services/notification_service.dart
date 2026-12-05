import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Wraps flutter_local_notifications.
///
/// Date reminders are scheduled with the Android AlarmManager, so they fire
/// even when the app is closed and are restored after a device restart
/// (see the boot receiver in AndroidManifest.xml).
/// Mileage reminders are shown immediately when the odometer reading
/// reaches the notify threshold.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(
    'autocare_reminders',
    'Service reminders',
    channelDescription: 'Reminders for upcoming car maintenance',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _details = NotificationDetails(android: _channel);

  /// Hour of day (local time) at which date reminders are delivered.
  static const int deliveryHour = 9;

  Future<void> init() async {
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
  }

  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> showNow(int id, String title, String body) async {
    try {
      await _plugin.show(id, title, body, _details);
    } catch (e) {
      debugPrint('Notification showNow failed: $e');
    }
  }

  /// Schedules a notification at [when] (local time). Past times are ignored.
  Future<void> schedule(int id, DateTime when, String title, String body) async {
    if (!when.isAfter(DateTime.now())) return;
    try {
      // Convert the absolute instant to a TZDateTime; UTC avoids needing the
      // device time-zone name while still firing at the right moment.
      final at = tz.TZDateTime.from(when, tz.UTC);
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        at,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Notification schedule failed: $e');
    }
  }

  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('Notification cancel failed: $e');
    }
  }
}
