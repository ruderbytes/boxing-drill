import 'package:audio_service/audio_service.dart';
import 'package:combo_caller/app.dart';
import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/features/drill/data/audio_service_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Composition root: menyiapkan dependensi platform lalu menyuntikkannya.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();

  final prefs = await SharedPreferences.getInstance();
  final handler = await AudioService.init(
    builder: DrillAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.leafox.boxingdrill.drill',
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
