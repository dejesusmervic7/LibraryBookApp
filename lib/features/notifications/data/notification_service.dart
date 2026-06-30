import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../books/domain/entities/book.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _dailyReminderId = 1001;

  Future<void> initialize() async {
    tz.initializeTimeZones();
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      macOS: iosSettings,
    );
    await _plugin.initialize(settings);
  }

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final macos = _plugin.resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(
            alert: true, badge: true, sound: true) ??
        await macos?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        true;
  }

  /// Schedule a daily reading reminder at [time].
  Future<void> scheduleDailyReminder(TimeOfDay time) async {
    final granted = await requestPermission();
    if (!granted) return;

    await _plugin.zonedSchedule(
      _dailyReminderId,
      '📚 Reading Reminder',
      'Read 20 minutes today — keep the momentum going!',
      _nextInstanceOf(time),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'book_library_daily',
          'Daily Reading Reminder',
          channelDescription: 'Daily reminder to keep up your reading habit.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelDailyReminder() {
    return _plugin.cancel(_dailyReminderId);
  }

  /// Schedule a per-book reading reminder at [book.reminderTime].
  Future<void> scheduleBookReminder(Book book) async {
    await cancelBookReminder(book.id);

    if (book.reminderTime == null) return;
    if (book.reminderTime!.isBefore(DateTime.now())) return;

    final granted = await requestPermission();
    if (!granted) return;

    final id = book.id.hashCode & 0x7FFFFFFF;
    final body = book.status == BookStatus.finished
        ? '⭐ You finished "${book.title}"! Rate it and find your next read.'
        : '📖 Time to continue reading "${book.title}"!';

    await _plugin.zonedSchedule(
      id,
      'Reading Reminder',
      body,
      tz.TZDateTime.from(book.reminderTime!, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'book_reading_reminders',
          'Book Reading Reminders',
          channelDescription:
              'Reminders to continue reading your current book.',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        macOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelBookReminder(String bookId) {
    final id = bookId.hashCode & 0x7FFFFFFF;
    return _plugin.cancel(id);
  }

  tz.TZDateTime _nextInstanceOf(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
