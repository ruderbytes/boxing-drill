import 'package:combo_caller/core/widgets/pill_option_selector.dart';
import 'package:combo_caller/features/settings/data/reminder_service.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/domain/entities/preset.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final isEn = settings.value?.voiceLanguage == VoiceLanguage.english;
    return SafeArea(
      child: settings.when(
        data: (s) => _SettingsForm(settings: s),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(
            isEn
                ? 'Failed to load settings: $error'
                : 'Gagal memuat pengaturan: $error',
          ),
        ),
      ),
    );
  }
}

class _SettingsForm extends ConsumerWidget {
  const _SettingsForm({required this.settings});

  final DrillSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(settingsProvider.notifier);
    final presets = ref.watch(presetsProvider).value ?? Preset.builtIns;
    final themeMode = ref.watch(themeModeProvider);
    final drillMode = ref.watch(drillModeProvider);
    final isEn = settings.voiceLanguage == VoiceLanguage.english;

    final reminderTimeText =
        '${settings.reminderHour.toString().padLeft(2, '0')}:${settings.reminderMinute.toString().padLeft(2, '0')}';
    final reminderValueText = settings.reminderEnabled
        ? (isEn ? 'On ($reminderTimeText)' : 'Aktif ($reminderTimeText)')
        : (isEn ? 'Off' : 'Mati');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        Text(isEn ? 'Settings' : 'Pengaturan',
            style: Theme.of(context).textTheme.headlineMedium),
        Text(
          isEn
              ? 'Adjust drill, rhythm, and voice coach settings.'
              : 'Sesuaikan drill, ritme, dan pelatih suara kamu.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),

        // Card Gabungan: Pengingat Latihan (Workout Reminder), Tampilan (Theme), Bahasa (Language), dan Tentang (About)
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              _AppSettingTile(
                icon: Icons.notifications_active_outlined,
                title: isEn ? 'Workout Reminder' : 'Pengingat Latihan',
                valueText: reminderValueText,
                onTap: () => _showReminderPicker(context, ref, settings, isEn),
              ),
              Divider(
                height: 1,
                thickness: 1,
                indent: 14,
                endIndent: 14,
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              _AppSettingTile(
                icon: Icons.wb_sunny_outlined,
                title: isEn ? 'Theme' : 'Tampilan',
                valueText: switch (themeMode) {
                  ThemeMode.system => isEn ? 'System' : 'Sistem',
                  ThemeMode.light => isEn ? 'Light' : 'Terang',
                  ThemeMode.dark => isEn ? 'Dark' : 'Gelap',
                },
                onTap: () => _showThemePicker(context, ref, themeMode, isEn),
              ),
              Divider(
                height: 1,
                thickness: 1,
                indent: 14,
                endIndent: 14,
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              _AppSettingTile(
                icon: Icons.translate_rounded,
                title: isEn ? 'Language' : 'Bahasa',
                valueText: isEn ? 'English' : 'Bahasa Indonesia',
                onTap: () => _showLanguagePicker(context, ref, settings.voiceLanguage, isEn),
              ),
              Divider(
                height: 1,
                thickness: 1,
                indent: 14,
                endIndent: 14,
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              _AppSettingTile(
                icon: Icons.info_outline_rounded,
                title: isEn ? 'About' : 'Tentang',
                valueText: 'v1.0.0',
                showChevron: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Tab mode latihan: Combo / Timer (mengikuti desain canvas & screen drill).
        _DrillModeSwitcher(
          selected: drillMode,
          onChanged: (mode) =>
              ref.read(drillModeProvider.notifier).setMode(mode),
        ),

        // Section khusus mode Combo.
        if (drillMode == DrillMode.combo) ...[
          const SizedBox(height: 10),
          // Preset.
          _SectionCard(
            title: isEn ? 'Presets' : 'Preset',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in presets)
                    InputChip(
                      label: Text(preset.nameFor(settings.voiceLanguage)),
                      onPressed: () => notifier.applyPreset(preset),
                      onDeleted: preset.builtIn
                          ? null
                          : () => ref
                              .read(presetsProvider.notifier)
                              .remove(preset.id),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.save_outlined, size: 18),
                    label:
                        Text(isEn ? 'Save as preset' : 'Simpan sebagai preset'),
                    onPressed: () => _savePreset(context, ref, settings),
                  ),
                ],
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),

        // Waktu & Ritme (khusus mode Combo).
        if (drillMode == DrillMode.combo)
          _SectionCard(
            title: isEn ? 'Time & Rhythm' : 'Waktu & Ritme',
            children: [
              _SliderTile(
                label: isEn ? 'Rounds' : 'Jumlah ronde',
                valueText: '${settings.rounds}',
                value: settings.rounds.toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(rounds: v.round())),
              ),
              _SliderTile(
                label: isEn ? 'Round duration' : 'Durasi ronde',
                valueText: '${settings.roundSeconds} ${isEn ? 'sec' : 'detik'}',
                value: settings.roundSeconds.toDouble(),
                min: 30,
                max: 600,
                divisions: 57,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(roundSeconds: v.round())),
              ),
              _SliderTile(
                label: isEn ? 'Rest duration' : 'Istirahat',
                valueText: '${settings.restSeconds} ${isEn ? 'sec' : 'detik'}',
                value: settings.restSeconds.toDouble(),
                min: 0,
                max: 180,
                divisions: 36,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(restSeconds: v.round())),
              ),
              _SliderTile(
                label: isEn ? 'Preparation time' : 'Waktu persiapan',
                valueText: '${settings.prepSeconds} ${isEn ? 'sec' : 'detik'}',
                value: settings.prepSeconds.toDouble(),
                min: 0,
                max: 30,
                divisions: 30,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(prepSeconds: v.round())),
              ),
              _SliderTile(
                label: isEn ? 'Pause between combos' : 'Jeda antar combo',
                valueText:
                    '${settings.comboPauseSeconds.toStringAsFixed(1)} ${isEn ? 'sec' : 'detik'}',
                value: settings.comboPauseSeconds,
                min: 0.5,
                max: 10,
                divisions: 19,
                onChanged: (v) => notifier
                    .change((s) => s.copyWith(comboPauseSeconds: _round1(v))),
              ),
              _SliderTile(
                label: isEn ? 'Pause between punches' : 'Jeda antar pukulan',
                valueText:
                    '${settings.punchGapSeconds.toStringAsFixed(1)} ${isEn ? 'sec' : 'detik'}',
                value: settings.punchGapSeconds,
                min: 0.2,
                max: 2,
                divisions: 18,
                onChanged: (v) => notifier
                    .change((s) => s.copyWith(punchGapSeconds: _round1(v))),
              ),
              // Switch dengan deskripsi, dalam kartu tersendiri.
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isEn ? 'Shuffle combos' : 'Acak urutan combo'),
                          Text(
                            isEn
                                ? 'Randomize combo sequence each round for reflexes.'
                                : 'Urutan pukulan diacak setiap ronde biar refleks.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: settings.shuffle,
                      onChanged: (v) =>
                          notifier.change((s) => s.copyWith(shuffle: v)),
                    ),
                  ],
                ),
              ),
            ],
          ),

        // Waktu (khusus mode Timer): hanya durasi drill murni.
        if (drillMode == DrillMode.timer)
          _SectionCard(
            title: isEn ? 'Time' : 'Waktu',
            children: [
              _SliderTile(
                label: isEn ? 'Rounds' : 'Jumlah ronde',
                valueText: '${settings.timerRounds}',
                value: settings.timerRounds.toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(timerRounds: v.round())),
              ),
              _SliderTile(
                label: isEn ? 'Round duration' : 'Durasi ronde',
                valueText: '${settings.timerRoundSeconds} ${isEn ? 'sec' : 'detik'}',
                value: settings.timerRoundSeconds.toDouble(),
                min: 30,
                max: 600,
                divisions: 57,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(timerRoundSeconds: v.round())),
              ),
              _SliderTile(
                label: isEn ? 'Rest' : 'Istirahat',
                valueText: '${settings.timerRestSeconds} ${isEn ? 'sec' : 'detik'}',
                value: settings.timerRestSeconds.toDouble(),
                min: 0,
                max: 180,
                divisions: 36,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(timerRestSeconds: v.round())),
              ),
              _SliderTile(
                label: isEn ? 'Preparation time' : 'Waktu persiapan',
                valueText: '${settings.timerPrepSeconds} ${isEn ? 'sec' : 'detik'}',
                value: settings.timerPrepSeconds.toDouble(),
                min: 0,
                max: 30,
                divisions: 30,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(timerPrepSeconds: v.round())),
              ),
            ],
          ),

        // Suara & Kuda-kuda (khusus mode Combo).
        if (drillMode == DrillMode.combo) ...[
          const SizedBox(height: 10),
          _SectionCard(
            title: isEn ? 'Voice & Stance' : 'Suara & Kuda-kuda',
            children: [
              _SliderTile(
                label: isEn ? 'Speech rate' : 'Kecepatan suara',
                valueText: '${settings.speechRate.toStringAsFixed(1)}x',
                value: settings.speechRate,
                min: 0.7,
                max: 1.8,
                divisions: 11,
                onChanged: (v) =>
                    notifier.change((s) => s.copyWith(speechRate: _round1(v))),
              ),
              const SizedBox(height: 8),
              _SectionLabel(isEn ? 'Stance' : 'Kuda-kuda'),
              const SizedBox(height: 8),
              PillOptionSelector<Stance>(
                options: Stance.values,
                selected: settings.stance,
                onChanged: (stance) =>
                    notifier.change((s) => s.copyWith(stance: stance)),
                labelBuilder: (stance) => switch (stance) {
                  Stance.orthodox => 'Orthodox',
                  Stance.southpaw => 'Southpaw',
                },
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  static double _round1(double v) => (v * 10).round() / 10;

  void _showReminderPicker(
      BuildContext context, WidgetRef ref, DrillSettings settings, bool isEn) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final currentSettings =
                ref.watch(settingsProvider).value ?? settings;
            final notifier = ref.read(settingsProvider.notifier);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEn ? 'Workout Reminder' : 'Pengingat Latihan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(isEn
                                    ? 'Daily Reminder'
                                    : 'Pengingat Harian'),
                                Text(
                                  isEn
                                      ? 'Receive a daily notification to stay consistent.'
                                      : 'Terima notifikasi harian untuk menjaga konsistensi.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: currentSettings.reminderEnabled,
                            onChanged: (v) async {
                              if (v) {
                                await Permission.notification.request();
                              }
                              await notifier.change(
                                  (s) => s.copyWith(reminderEnabled: v));
                              setModalState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                    if (currentSettings.reminderEnabled) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(
                              hour: currentSettings.reminderHour,
                              minute: currentSettings.reminderMinute,
                            ),
                          );
                          if (picked != null) {
                            await notifier.change((s) => s.copyWith(
                                  reminderHour: picked.hour,
                                  reminderMinute: picked.minute,
                                ));
                            setModalState(() {});
                          }
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(isEn ? 'Reminder Time' : 'Waktu Pengingat'),
                              Row(
                                children: [
                                  Text(
                                    '${currentSettings.reminderHour.toString().padLeft(2, '0')}:${currentSettings.reminderMinute.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 18,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await ReminderService.instance
                                    .showTestNotification(isEn: isEn);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEn
                                            ? 'Instant test notification sent!'
                                            : 'Notifikasi tes instan berhasil dikirim!',
                                      ),
                                    ),
                                  );
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.notifications_active_outlined,
                                  size: 16),
                              label: Text(
                                isEn ? 'Test Now' : 'Tes Instan',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await ReminderService.instance
                                    .scheduleTestInSeconds(10, isEn: isEn);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEn
                                            ? 'Scheduled test in 10 seconds! Lock phone now.'
                                            : 'Tes dijadwalkan dalam 10 detik! Kunci HP kamu sekarang.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.timer_outlined, size: 16),
                              label: Text(
                                isEn ? 'Test 10s' : 'Tes 10 Detik',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => openAppSettings(),
                          icon: const Icon(Icons.settings_suggest_outlined, size: 16),
                          label: Text(
                            isEn
                                ? 'Allow Autostart / Unrestricted Battery'
                                : 'Izinkan Autostart / Buka Pengaturan HP',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showThemePicker(BuildContext context, WidgetRef ref, ThemeMode current, bool isEn) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final notifier = ref.read(themeModeProvider.notifier);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    isEn ? 'Select Theme' : 'Pilih Tampilan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.brightness_auto_outlined),
                  title: Text(isEn ? 'System' : 'Sistem'),
                  trailing: current == ThemeMode.system
                      ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    notifier.setMode(ThemeMode.system);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.light_mode_outlined),
                  title: Text(isEn ? 'Light' : 'Terang'),
                  trailing: current == ThemeMode.light
                      ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    notifier.setMode(ThemeMode.light);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.dark_mode_outlined),
                  title: Text(isEn ? 'Dark' : 'Gelap'),
                  trailing: current == ThemeMode.dark
                      ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    notifier.setMode(ThemeMode.dark);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguagePicker(BuildContext context, WidgetRef ref, VoiceLanguage current, bool isEn) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final notifier = ref.read(settingsProvider.notifier);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    isEn ? 'Select Language' : 'Pilih Bahasa',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: const Text('English'),
                  trailing: current == VoiceLanguage.english
                      ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    notifier.change((s) => s.copyWith(voiceLanguage: VoiceLanguage.english));
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: const Text('Bahasa Indonesia'),
                  trailing: current == VoiceLanguage.indonesian
                      ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    notifier.change((s) => s.copyWith(voiceLanguage: VoiceLanguage.indonesian));
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _savePreset(
      BuildContext context, WidgetRef ref, DrillSettings current) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _PresetNameDialog(language: current.voiceLanguage),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(presetsProvider.notifier).saveFrom(current, name);
  }
}

/// Item list tile kustom mengikuti desain gambar screenshot settings.
class _AppSettingTile extends StatelessWidget {
  const _AppSettingTile({
    required this.icon,
    required this.title,
    required this.valueText,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String valueText;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            // Icon Badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 20,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 14),
            // Title
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
              ),
            ),
            // Value + Chevron
            Text(
              valueText,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (showChevron) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kartu section bergaya canvas: permukaan membulat berisi kontrol-kontrol.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 2),
              child: _SectionLabel(title!),
            ),
            const SizedBox(height: 8),
          ],
          ...children,
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
}

class _PresetNameDialog extends StatefulWidget {
  const _PresetNameDialog({required this.language});

  final VoiceLanguage language;

  @override
  State<_PresetNameDialog> createState() => _PresetNameDialogState();
}

class _PresetNameDialogState extends State<_PresetNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.language == VoiceLanguage.english;
    return AlertDialog(
      title: Text(isEn ? 'Save Preset' : 'Simpan preset'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration:
            InputDecoration(labelText: isEn ? 'Preset Name' : 'Nama preset'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(isEn ? 'Cancel' : 'Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(isEn ? 'Save' : 'Simpan'),
        ),
      ],
    );
  }
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(label), Text(valueText)],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      );
}

/// Switcher Pill untuk mode Drill (Combo / Timer) persis seperti pada screen Drill.
class _DrillModeSwitcher extends StatelessWidget {
  const _DrillModeSwitcher({
    required this.selected,
    required this.onChanged,
  });

  final DrillMode selected;
  final ValueChanged<DrillMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);
    const onPrimaryColor = Colors.white;
    final surfaceColor = scheme.surfaceContainerLow;
    final inkDimColor = scheme.onSurfaceVariant;

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(DrillMode.combo),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: selected == DrillMode.combo ? primaryColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Combo',
                  style: TextStyle(
                    color: selected == DrillMode.combo ? onPrimaryColor : inkDimColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(DrillMode.timer),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: selected == DrillMode.timer ? primaryColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Timer',
                  style: TextStyle(
                    color: selected == DrillMode.timer ? onPrimaryColor : inkDimColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
