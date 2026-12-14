import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class ReminderPreferences {
  const ReminderPreferences({required this.enabled, required this.time});

  final bool enabled;
  final TimeOfDay time;
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const _notificationId = 1;
  static const _channelId = 'daily_study_reminder';
  static const _enabledKey = 'reminder_enabled';
  static const _hourKey = 'reminder_hour';
  static const _minuteKey = 'reminder_minute';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void>? _initialization;

  Future<void> init() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));

    final initialized = await _notifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    if (initialized != true) {
      throw StateError('Bildirim servisi başlatılamadı.');
    }

    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            'Günlük çalışma hatırlatması',
            description: 'KPSS çalışma hatırlatmaları',
            importance: Importance.high,
          ),
        );
  }

  Future<ReminderPreferences> loadPrefs() async {
    final preferences = await SharedPreferences.getInstance();
    return ReminderPreferences(
      enabled: preferences.getBool(_enabledKey) ?? false,
      time: TimeOfDay(
        hour: preferences.getInt(_hourKey) ?? 20,
        minute: preferences.getInt(_minuteKey) ?? 0,
      ),
    );
  }

  Future<void> restoreOnStart() async {
    await init();
    final reminder = await loadPrefs();
    if (reminder.enabled && await hasPermission()) {
      await scheduleDaily(reminder.time);
    }
  }

  Future<bool> hasPermission() async =>
      (await Permission.notification.status).isGranted;

  Future<bool> isPermanentlyDenied() async =>
      (await Permission.notification.status).isPermanentlyDenied;

  Future<bool> requestPermission() async =>
      (await Permission.notification.request()).isGranted;

  Future<bool> openSettings() => openAppSettings();

  Future<bool> scheduleDaily(TimeOfDay time) async {
    try {
      await init();
      final now = timezone.TZDateTime.now(timezone.local);
      var scheduledTime = timezone.TZDateTime(
        timezone.local,
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      if (!scheduledTime.isAfter(now)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }

      await _notifications.zonedSchedule(
        _notificationId,
        'KPSS çalışma zamanı',
        'Bugünkü çalışma hedefini tamamlamayı unutma.',
        scheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Günlük çalışma hatırlatması',
            channelDescription: 'KPSS çalışma hatırlatmaları',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_enabledKey, true);
      await preferences.setInt(_hourKey, time.hour);
      await preferences.setInt(_minuteKey, time.minute);
      return true;
    } catch (error, stackTrace) {
      debugPrint('Günlük bildirim zamanlanamadı: $error\n$stackTrace');
      return false;
    }
  }

  Future<void> cancelReminder() async {
    await init();
    await _notifications.cancel(_notificationId);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_enabledKey, false);
  }
}
