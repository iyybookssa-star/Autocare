/// Android local notification service backed by `flutter_local_notifications`.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Singleton wrapper around `flutter_local_notifications`.
///
/// Date reminders are scheduled with Android's AlarmManager so they fire even
/// when the app is closed and are restored after reboot via the manifest boot
/// receiver. Mileage reminders are delivered immediately via [showNow].
class NotificationService {
  NotificationService._();

  /// Shared singleton instance used by [AppState] and app startup.
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(
    'autocare_reminders',
    'Service reminders',
    channelDescription: 'Reminders for upcoming car maintenance',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _details = NotificationDetails(android: _channel);

  /// Local hour of day (09:00) at which scheduled date reminders are delivered.
  static const int deliveryHour = 9;

  /// Initializes timezone data and the underlying notification plugin.
  ///
  /// Side effect: registers the Android notification icon and channel settings.
  Future<void> init() async {
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
  }

  /// Prompts for runtime notification permission on Android 13+ (API 33+).
  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Displays an immediate notification with [id], [title], and [body].
  ///
  /// Swallows platform exceptions so notification failures never block saving.
  Future<void> showNow(int id, String title, String body) async {
    try {
      await _plugin.show(id, title, body, _details);
    } catch (e) {
      debugPrint('Notification showNow failed: $e');
    }
  }

  /// Schedules a notification with [id], [title], and [body] at local time [when].
  ///
  /// Past timestamps are ignored. Swallows platform exceptions so scheduling
  /// errors never prevent database persistence or form dismissal.
  Future<void> schedule(int id, DateTime when, String title, String body) async {
    if (!when.isAfter(DateTime.now())) return;
    try {
      // Converting the local instant to UTC avoids needing the device's IANA
      // timezone name while still firing at the exact same wall-clock instant.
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

  /// Cancels any pending or delivered notification with [id].
  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('Notification cancel failed: $e');
    }
  }
}
