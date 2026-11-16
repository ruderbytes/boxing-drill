# Boxing Drill

Aplikasi Android (Flutter) untuk latihan tinju: atur combo seperti `1-1-2`, lalu aplikasi
menyebutkan "jab, jab, cross" lewat suara pelatih, bahkan saat layar mati.

## Menjalankan

Butuh Flutter 3.35+ (Dart 3.9+).

```bash
./setup.sh      # flutter create (android) + patch manifest + flutter pub get
flutter analyze
flutter test
flutter run
```

`setup.sh` menimpa `AndroidManifest.xml` dan `MainActivity.kt` dengan versi di `android_patch/`
(foreground service, tombol media, izin notifikasi, dan `AudioServiceActivity`).
Jika versi paket bentrok, jalankan `flutter pub upgrade --major-versions`.

## Fitur MVP

| Area | Fitur |
|---|---|
| Combo | editor `1-1-2`, kode 1-6 + S/R/B, aktif/nonaktif, hapus (geser), orthodox/southpaw |
| Drill | timer ronde & istirahat, jeda antar combo/pukulan, acak/berurutan, sorotan pukulan, bel |
| Audio & Android | rekaman suara (TTS cadangan), foreground service + notifikasi jeda/stop, ducking musik, auto-pause telepon & earbud dicabut, tombol earbud/Bluetooth |
| Penyimpanan | combo & pengaturan tersimpan, preset (bawaan + buatan sendiri) |

## Arsitektur (Clean Architecture per fitur)

```
lib/
  main.dart, app.dart          composition root & MaterialApp
  core/                        DI (providers.dart), router, theme
  features/
    combos/     domain (Punch, Combo, AddCombo)  | data (SharedPreferences) | presentation
    settings/   domain (DrillSettings, Preset)   | data                     | presentation
    drill/      domain (DrillEngine, ports, StartDrill)
                data   (HybridVoiceCoach, AssetBellPlayer, audio_service)
                presentation (DrillController, DrillPage)
```

- **domain** murni Dart, tanpa import Flutter selain `@immutable`. `DrillEngine` hanya bergantung
  pada port (`VoiceCoach`, `BellPlayer`, `BackgroundSession`), jadi bisa dites tanpa device.
- **data** mengimplementasikan port memakai `just_audio`, `flutter_tts`, `audio_service`,
  `audio_session`, dan `shared_preferences`.
- **presentation** memakai Riverpod 3 (`Notifier`/`AsyncNotifier`, tanpa code generation) dan `go_router`.

## Rekaman suara pelatih

Tanpa rekaman, aplikasi memakai TTS. Untuk suara pelatih, taruh 9 berkas per bahasa:

```
assets/audio/voices/en/   (atau id/)
  jab.mp3  cross.mp3  left_hook.mp3  right_hook.mp3
  left_uppercut.mp3  right_uppercut.mp3  slip.mp3  roll.mp3  block.mp3
```

Klip dipakai otomatis jika ada. Kuda-kuda southpaw hanya menukar klip yang diputar.
Potong rekaman setajam mungkin (tanpa hening di awal/akhir) agar ritme terasa rapat.
Bel ada di `assets/audio/bell.wav` (bisa diganti).

## Catatan teknis

- `audio_service` dipakai sebagai foreground service sekaligus media session. Notifikasi tetap
  foreground saat jeda (`androidStopForegroundOnPause: false`).
- Notifikasi butuh izin `POST_NOTIFICATIONS` (Android 13+); diminta saat drill dimulai.
- Beberapa merek HP mematikan aplikasi latar belakang secara agresif; arahkan pengguna
  menonaktifkan battery optimization bila drill terhenti saat layar mati.

## Langkah berikutnya

Layar tetap menyala saat drill (`wakelock_plus`), riwayat latihan (drift), combo library per level,
mode reaksi, voice pack, haptic, Wear OS.
