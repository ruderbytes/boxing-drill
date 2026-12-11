import 'dart:async';
import 'dart:developer' as developer;

import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _activeTestTimer;
  Timer? _activeReminderTimer;

  static const _reminderId = 888;
  static const _channelId = 'boxing_drill_reminder_v6';
  static const _channelName = 'Pengingat Latihan Tinju';

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      try {
        tz.setLocalLocation(tz.getLocation(timeZoneName));
      } on Object {
        final offsetHours = DateTime.now().timeZoneOffset.inHours;
        final fallbackName = switch (offsetHours) {
          8 => 'Asia/Makassar', // WITA (UTC+8)
          7 => 'Asia/Jakarta',  // WIB (UTC+7)
          9 => 'Asia/Jayapura', // WIT (UTC+9)
          _ => 'UTC',
        };
        tz.setLocalLocation(tz.getLocation(fallbackName));
      }
    } on Object {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Makassar'));
      } on Object {
        // Fallback UTC
      }
    }

    developer.log('ReminderService initialized with timezone: ${tz.local.name}');

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        developer.log('Notification clicked by user: ID ${details.id}');
      },
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'Notifikasi pengingat latihan harian Boxing Drill',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(channel);

    try {
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    } on Object {
      // Ignored
    }

    _initialized = true;
  }

  /// Mengirim notifikasi langsung dari WorkManager background task / foreground.
  Future<void> showDirectNotification({
    required String title,
    required String body,
  }) async {
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifikasi pengingat latihan harian Boxing Drill',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.reminder,
      audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      _reminderId,
      title,
      body,
      notificationDetails,
    );
    developer.log('Direct notification delivered from WorkManager/background (ID $_reminderId)');
  }

  /// Mengirim notifikasi tes secara langsung (instan) untuk pengujian.
  Future<void> showTestNotification({required bool isEn}) async {
    await initialize();
    await Permission.notification.request();

    final title = isEn ? '🥊 Boxing Drill Test' : '🥊 Tes Notifikasi Boxing Drill';
    final body = isEn
        ? 'Workout reminders are working properly on your device!'
        : 'Notifikasi pengingat latihan berhasil terpasang di HP kamu!';

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifikasi pengingat latihan harian Boxing Drill',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.reminder,
      audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      999,
      title,
      body,
      notificationDetails,
    );
    developer.log('Instant test notification sent (ID 999)');
  }

  /// Menjadwalkan notifikasi tes presisi tinggi dalam [seconds] detik ke depan.
  Future<void> scheduleTestInSeconds(int seconds, {required bool isEn}) async {
    await initialize();
    await Permission.notification.request();

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    try {
      await androidPlugin?.requestExactAlarmsPermission();
    } on Object {
      // Ignored
    }

    final title = isEn ? '🥊 Scheduled Test Passed!' : '🥊 Tes Penjadwalan Berhasil!';
    final body = isEn
        ? 'Scheduled notification was delivered successfully on your device!'
        : 'Notifikasi terjadwal berhasil berbunyi di HP kamu!';

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifikasi pengingat latihan harian Boxing Drill',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.reminder,
      audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    // 1. Eksekusi langsung via Dart Timer instan saat aplikasi aktif
    _activeTestTimer?.cancel();
    _activeTestTimer = Timer(Duration(seconds: seconds), () async {
      await _notifications.show(
        998,
        title,
        body,
        notificationDetails,
      );
      developer.log('Active test timer fired and delivered notification (ID 998)');
    });

    // 2. Eksekusi via WorkManager Android System JobScheduler Daemon
    try {
      await Workmanager().registerOneOffTask(
        'task_test_${DateTime.now().millisecondsSinceEpoch}',
        'workoutReminderTask',
        initialDelay: Duration(seconds: seconds),
        inputData: {
          'title': title,
          'body': body,
        },
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
      developer.log('WorkManager task registered for $seconds seconds');
    } on Object catch (e) {
      developer.log('WorkManager error: $e');
    }

    // 3. Eksekusi via zonedSchedule AlarmManager sistem Android
    final targetTime = DateTime.now().add(Duration(seconds: seconds));
    final scheduledTime = tz.TZDateTime.from(targetTime, tz.local);

    await _safeZonedSchedule(
      id: 998,
      title: title,
      body: body,
      scheduledTime: scheduledTime,
      notificationDetails: notificationDetails,
    );
  }

  /// Menjadwalkan pengingat harian berulang atau membatalkannya jika tidak aktif.
  Future<void> syncReminder(DrillSettings settings, {int streak = 0}) async {
    await initialize();

    await _notifications.cancel(_reminderId);
    _activeReminderTimer?.cancel();

    if (!settings.reminderEnabled) {
      developer.log('Reminder disabled. Cancelled notification ID $_reminderId.');
      try {
        await Workmanager().cancelByUniqueName('daily_workout_reminder_job');
      } on Object catch (e) {
        developer.log('WorkManager cancel error: $e');
      }
      return;
    }

    await Permission.notification.request();

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    try {
      await androidPlugin?.requestExactAlarmsPermission();
    } on Object {
      // Ignored
    }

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
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.reminder,
      audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    // Hitung sisa durasi menuju jam target
    final nowLocal = DateTime.now();
    var targetLocal = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
      settings.reminderHour,
      settings.reminderMinute,
    );
    if (targetLocal.isBefore(nowLocal)) {
      targetLocal = targetLocal.add(const Duration(days: 1));
    }
    final delay = targetLocal.difference(nowLocal);

    // 1. Eksekusi via in-app Timer instan
    _activeReminderTimer = Timer(delay, () async {
      await _notifications.show(
        _reminderId,
        title,
        body,
        notificationDetails,
      );
      developer.log('Active reminder timer fired and delivered notification (ID $_reminderId)');
    });

    // 2. Eksekusi via WorkManager JobScheduler (survives app force-kill / swipe-away)
    try {
      await Workmanager().registerOneOffTask(
        'daily_workout_reminder_job',
        'workoutReminderTask',
        initialDelay: delay,
        inputData: {
          'title': title,
          'body': body,
        },
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
      developer.log('WorkManager daily task registered for delay: $delay');
    } on Object catch (e) {
      developer.log('WorkManager daily task error: $e');
    }

    // 3. Eksekusi via zonedSchedule AlarmManager sistem Android
    await _safeZonedSchedule(
      id: _reminderId,
      title: title,
      body: body,
      scheduledTime: scheduledTime,
      notificationDetails: notificationDetails,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Helper privat untuk mencoba strategi penjadwalan secara aman dengan prioritas mode alarmClock.
  Future<void> _safeZonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledTime,
    required NotificationDetails notificationDetails,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    developer.log(
      'Scheduling notification ID $id at $scheduledTime (TZ: ${tz.local.name}, Offset: ${scheduledTime.timeZoneOffset})',
    );

    // Mode alarmClock adalah mode alarm waker native yang TIDAK DIHAPUS saat aplikasi di force-stop / swipe-away dari Recent Apps
    try {
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchDateTimeComponents,
      );
      developer.log('Scheduled successfully with alarmClock: ID $id');
    } on Object catch (e1) {
      developer.log('alarmClock failed: $e1. Fallback to exactAllowWhileIdle...');
      try {
        await _notifications.zonedSchedule(
          id,
          title,
          body,
          scheduledTime,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: matchDateTimeComponents,
        );
        developer.log('Scheduled successfully with exactAllowWhileIdle: ID $id');
      } on Object catch (e2) {
        developer.log('exactAllowWhileIdle failed: $e2. Fallback to inexactAllowWhileIdle...');
        await _notifications.zonedSchedule(
          id,
          title,
          body,
          scheduledTime,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: matchDateTimeComponents,
        );
        developer.log('Scheduled successfully with inexactAllowWhileIdle: ID $id');
      }
    }

    final pending = await _notifications.pendingNotificationRequests();
    developer.log(
      'Current pending notifications count: ${pending.length}, items: ${pending.map((p) => "[id:${p.id}, title:${p.title}]").toList()}',
    );
  }

  /// Helper diagnosis untuk memeriksa status lengkap notifikasi & timezone.
  Future<Map<String, dynamic>> getDiagnosticInfo() async {
    await initialize();

    final notifGranted = await Permission.notification.isGranted;
    final exactGranted = await Permission.scheduleExactAlarm.isGranted;
    final pending = await _notifications.pendingNotificationRequests();

    final now = tz.TZDateTime.now(tz.local);

    return {
      'timezone': tz.local.name,
      'timezoneOffset': now.timeZoneOffset.toString(),
      'nowLocal': now.toString(),
      'notificationPermissionGranted': notifGranted,
      'exactAlarmPermissionGranted': exactGranted,
      'pendingNotificationCount': pending.length,
      'pendingNotifications': pending
          .map((p) => {
                'id': p.id,
                'title': p.title,
                'body': p.body,
                'payload': p.payload,
              })
          .toList(),
    };
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final nowLocal = DateTime.now();
    var scheduledLocal = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
      hour,
      minute,
    );

    if (scheduledLocal.isBefore(nowLocal)) {
      scheduledLocal = scheduledLocal.add(const Duration(days: 1));
    }

    return tz.TZDateTime.from(scheduledLocal, tz.local);
  }
}
