import 'dart:async';

import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _reminderId = 888;
  static const _channelId = 'boxing_drill_reminder';
  static const _channelName = 'Pengingat Latihan Tinju';

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } on Object {
      // Fallback if timezone lookup is not available
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(initSettings);

    // Buat notification channel dengan Importance High untuk Android 8.0+
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'Notifikasi pengingat latihan harian Boxing Drill',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    _initialized = true;
  }

  /// Menjadwalkan pengingat harian atau membatalkannya jika tidak aktif.
  Future<void> syncReminder(DrillSettings settings, {int streak = 0}) async {
    await initialize();

    if (!settings.reminderEnabled) {
      await _notifications.cancel(_reminderId);
      return;
    }

    // Minta izin notifikasi Android 13+
    await Permission.notification.request();

    final isEn = settings.voiceLanguage == VoiceLanguage.english;

    final title = isEn
        ? (streak > 0 ? '🔥 Keep your $streak-day streak alive!' : '🥊 Time for your boxing drill!')
        : (streak > 0 ? '🔥 Streak $streak hari kamu menanti!' : '🥊 Waktunya latihan tinju!');

    final body = isEn
        ? (streak > 0
            ? 'Stay consistent and complete your workout today.'
            : 'Get a quick 10-minute combo session in today.')
        : (streak > 0
            ? 'Pertahankan konsistensi dan selesaikan latihan harian kamu hari ini.'
            : 'Cukup 10 menit latihan combo untuk tubuh segar & refleks tajam hari ini.');

    final scheduledTime = _nextInstanceOfTime(
      settings.reminderHour,
      settings.reminderMinute,
    );

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifikasi pengingat latihan harian Boxing Drill',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    try {
      await _notifications.zonedSchedule(
        _reminderId,
        title,
        body,
        scheduledTime,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } on Object {
      // In case exact alarm permission is restricted on certain Android OS versions,
      // fallback to inexact scheduling.
      await _notifications.zonedSchedule(
        _reminderId,
        title,
        body,
        scheduledTime,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexact,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
