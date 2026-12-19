import 'package:audio_service/audio_service.dart';
import 'package:combo_caller/app.dart';
import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/features/drill/data/audio_service_session.dart';
import 'package:combo_caller/features/settings/data/reminder_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final title = inputData?['title'] as String? ?? '🥊 Waktunya Latihan Tinju!';
      final body = inputData?['body'] as String? ?? 'Cukup 10 menit latihan combo untuk tubuh segar & refleks tajam hari ini.';
      await ReminderService.instance.showDirectNotification(
        title: title,
        body: body,
      );
    } catch (_) {}
    return Future.value(true);
  });
}

/// Composition root: menyiapkan dependensi platform lalu menyuntikkannya.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  } catch (_) {}
  await MobileAds.instance.initialize();

  final prefs = await SharedPreferences.getInstance();
  final handler = await AudioService.init(
    builder: DrillAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.leafox.photowatermark.drill',
      androidNotificationChannelName: 'Latihan tinju',
      // Tetap foreground saat pause supaya drill tidak dimatikan sistem.
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false,
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        backgroundSessionProvider.overrideWithValue(AudioServiceBackgroundSession(handler)),
      ],
      child: const ComboCallerApp(),
    ),
  );
}
