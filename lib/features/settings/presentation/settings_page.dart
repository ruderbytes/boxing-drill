import 'package:combo_caller/core/widgets/pill_option_selector.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final presetAsync = ref.watch(presetStateProvider);
    final isEn = settings.value?.voiceLanguage == VoiceLanguage.english;

    return SafeArea(
      child: settings.when(
        data: (s) => presetAsync.when(
          data: (pState) => _SettingsForm(settings: s, presetState: pState),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error: $err')),
        ),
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
  const _SettingsForm({
    required this.settings,
    required this.presetState,
  });

  final DrillSettings settings;
  final PresetState presetState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final drillMode = ref.watch(drillModeProvider);
    final presetNotifier = ref.read(presetStateProvider.notifier);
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

        // Card Gabungan: Pengingat Latihan, Tampilan, Bahasa, dan Tentang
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

        // Tab mode latihan: Combo / Timer
        _DrillModeSwitcher(
          selected: drillMode,
          onChanged: (mode) =>
              ref.read(drillModeProvider.notifier).setMode(mode),
        ),
        const SizedBox(height: 16),

        // Kartu khusus mode Combo: Saved Presets & Time & Rhythm
        if (drillMode == DrillMode.combo) ...[
          _SavedPresetsCard(
            presetState: presetState,
            onSelectPreset: (id) => _handleSelectPreset(context, ref, presetState, id),
            onSeeAll: () => _showSeeAllSheet(context, ref, presetState, isEn),
            isEn: isEn,
          ),
          const SizedBox(height: 16),
          _TimeAndRhythmCard(
            drillMode: drillMode,
            presetState: presetState,
            presetNotifier: presetNotifier,
            isEn: isEn,
            onShowProPaywall: () => _showProPaywall(context, ref, isEn),
          ),
          const SizedBox(height: 10),
        ],

        // Kartu khusus mode Timer: Timer Settings murni dengan Row Tiles & Cupertino Wheel Pickers
        if (drillMode == DrillMode.timer) ...[
          Builder(
            builder: (context) {
              final scheme = Theme.of(context).colorScheme;
              final roundsOptions = List.generate(20, (i) => i + 1);
              final prepOptions = List.generate(31, (i) => i);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionCard(
                    title: isEn ? 'Timer Settings' : 'Pengaturan Timer',
                    children: [
                      _ValueTile(
                        label: isEn ? 'Rounds' : 'Jumlah ronde',
                        valueText: '${settings.timerRounds}',
                        onTap: () {
                          _showSingleValuePickerSheet<int>(
                            context: context,
                            title: isEn ? 'Rounds' : 'Jumlah ronde',
                            initialValue: settings.timerRounds,
                            options: roundsOptions,
                            formatVal: (val) => '$val',
                            defaultValue: 5,
                            isEn: isEn,
                            onSave: (val) => ref
                                .read(settingsProvider.notifier)
                                .change((s) => s.copyWith(timerRounds: val)),
                          );
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
                      _ValueTile(
                        label: isEn ? 'Round duration' : 'Durasi ronde',
                        valueText: '${settings.timerRoundSeconds} sec',
                        onTap: () {
                          _showDoubleDurationPickerSheet(
                            context: context,
                            title: isEn ? 'Round duration' : 'Durasi ronde',
                            initialSeconds: settings.timerRoundSeconds,
                            minSeconds: 30,
                            maxSeconds: 600,
                            defaultSeconds: 120,
                            isEn: isEn,
                            onSave: (val) => ref
                                .read(settingsProvider.notifier)
                                .change((s) => s.copyWith(timerRoundSeconds: val)),
                          );
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
                      _ValueTile(
                        label: isEn ? 'Rest duration' : 'Istirahat',
                        valueText: '${settings.timerRestSeconds} sec',
                        onTap: () {
                          _showDoubleDurationPickerSheet(
                            context: context,
                            title: isEn ? 'Rest duration' : 'Istirahat',
                            initialSeconds: settings.timerRestSeconds,
                            minSeconds: 0,
                            maxSeconds: 180,
                            defaultSeconds: 30,
                            isEn: isEn,
                            onSave: (val) => ref
                                .read(settingsProvider.notifier)
                                .change((s) => s.copyWith(timerRestSeconds: val)),
                          );
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
                      _ValueTile(
                        label: isEn ? 'Preparation time' : 'Waktu persiapan',
                        valueText: '${settings.timerPrepSeconds} sec',
                        onTap: () {
                          _showSingleValuePickerSheet<int>(
                            context: context,
                            title: isEn ? 'Preparation time' : 'Waktu persiapan',
                            initialValue: settings.timerPrepSeconds,
                            options: prepOptions,
                            formatVal: (val) => '$val sec',
                            defaultValue: 5,
                            isEn: isEn,
                            onSave: (val) => ref
                                .read(settingsProvider.notifier)
                                .change((s) => s.copyWith(timerPrepSeconds: val)),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
        ],

        // Suara & Kuda-kuda (khusus mode Combo)
        if (drillMode == DrillMode.combo) ...[
          const SizedBox(height: 10),
          _SectionCard(
            title: isEn ? 'Voice & Stance' : 'Suara & Kuda-kuda',
            children: [
              _ValueTile(
                label: isEn ? 'Speech rate' : 'Kecepatan suara',
                valueText: '${settings.speechRate.toStringAsFixed(1)}x',
                onTap: () {
                  final speechRateOptions = List.generate(
                    12,
                    (i) => (7 + i) / 10.0,
                  ); // 0.7 to 1.8

                  _showSingleValuePickerSheet<double>(
                    context: context,
                    title: isEn ? 'Speech rate' : 'Kecepatan suara',
                    initialValue: _round1(settings.speechRate),
                    options: speechRateOptions,
                    formatVal: (val) => '${val.toStringAsFixed(1)}x',
                    defaultValue: 1.1,
                    isEn: isEn,
                    onSave: (val) => ref
                        .read(settingsProvider.notifier)
                        .change((s) => s.copyWith(speechRate: val)),
                  );
                },
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 12),
              _SectionLabel(isEn ? 'Stance' : 'Kuda-kuda'),
              const SizedBox(height: 8),
              PillOptionSelector<Stance>(
                options: Stance.values,
                selected: settings.stance,
                onChanged: (stance) => ref
                    .read(settingsProvider.notifier)
                    .change((s) => s.copyWith(stance: stance)),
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

  Future<void> _handleSelectPreset(
    BuildContext context,
    WidgetRef ref,
    PresetState state,
    String targetId,
  ) async {
    if (state.activePresetId == targetId) return;

    final isProUser = ref.read(isProUserProvider);
    final targetPreset = state.presets.firstWhere((p) => p.id == targetId, orElse: () => state.customPreset);
    final isEn = state.activeSettings.voiceLanguage == VoiceLanguage.english;

    if (targetPreset.isPro && !isProUser) {
      _showProPaywall(context, ref, isEn);
      return;
    }

    // Popup "Unsaved Changes" HANYA muncul jika chip yang aktif adalah Preset User dan nilainya diubah (isEdited)
    if (state.activeType == PresetType.user && state.isEdited) {
      final action = await showDialog<_UnsavedAction>(
        context: context,
        builder: (_) => _UnsavedChangesDialog(isEn: isEn),
      );

      if (action == null || action == _UnsavedAction.cancel || !context.mounted) return;

      if (action == _UnsavedAction.save) {
        await ref.read(presetStateProvider.notifier).updateUserPreset();
      }
    }

    await ref.read(presetStateProvider.notifier).selectPreset(targetId);
  }

  void _showProPaywall(BuildContext context, WidgetRef ref, bool isEn) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top drag handle pill
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title
                  Text(
                    'Unlock Boxing Drill PRO',
                    style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: 6),

                  // Subtitle
                  Text(
                    isEn
                        ? 'Get unlimited custom combos, remove all ads, and access 5 pro presets.'
                        : 'Dapatkan combo kustom tanpa batas, bebas iklan, dan akses 5 preset pro.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontSize: 14,
                          height: 1.35,
                        ),
                  ),
                  const SizedBox(height: 16),

                  Divider(
                    height: 1,
                    thickness: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 18),

                  // Feature 1: Remove All Ads
                  _buildPaywallItem(
                    primaryColor: primaryColor,
                    scheme: scheme,
                    title: isEn ? 'Remove All Ads' : 'Hapus Semua Iklan',
                    subtitle: isEn
                        ? 'No banner ads or interruptions during workouts'
                        : 'Bebas iklan banner dan gangguan saat latihan',
                  ),
                  const SizedBox(height: 16),

                  // Feature 2: Unlimited Custom Combos
                  _buildPaywallItem(
                    primaryColor: primaryColor,
                    scheme: scheme,
                    title: isEn ? 'Unlimited Custom Combos' : 'Custom Combo Tanpa Batas',
                    subtitle: isEn
                        ? 'Create endless punch sequences without restrictions'
                        : 'Buat urutan pukulan tanpa batasan',
                  ),
                  const SizedBox(height: 16),

                  // Feature 3: 5 Pro Presets (built-in)
                  _buildPaywallItem(
                    primaryColor: primaryColor,
                    scheme: scheme,
                    title: isEn ? '5 Pro Presets (built-in)' : '5 Preset Pro Bawaan',
                    subtitle: isEn
                        ? 'Heavy Bag Burnout, Speed & Reflex, and more'
                        : 'Heavy Bag Burnout, Speed & Reflex, dan lainnya',
                  ),
                  const SizedBox(height: 16),

                  // Feature 4: Create Custom Presets
                  _buildPaywallItem(
                    primaryColor: primaryColor,
                    scheme: scheme,
                    title: isEn ? 'Create Custom Presets' : 'Buat Preset Kustom',
                    subtitle: isEn ? 'Save your own training settings' : 'Simpan pengaturan latihan kamu sendiri',
                  ),
                  const SizedBox(height: 24),

                  // Unlock Pro Button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        ref.read(isProUserProvider.notifier).state = true;
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isEn ? 'Boxing Drill PRO Unlocked!' : 'Boxing Drill PRO Berhasil Dibuka!',
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: Text(isEn ? 'Unlock Pro — Rp 29.000' : 'Buka Pro — Rp 29.000'),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Maybe Later Button
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        isEn ? 'Maybe Later' : 'Nanti Saja',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaywallItem({
    required Color primaryColor,
    required ColorScheme scheme,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.check_circle_rounded,
          color: primaryColor,
          size: 22,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<String?> _promptPresetName(
    BuildContext context,
    WidgetRef ref,
    VoiceLanguage lang, {
    String? initialName,
    String? excludeId,
  }) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _PresetNameInputDialog(
        language: lang,
        initialName: initialName,
        excludeId: excludeId,
      ),
    );
    return name;
  }

  void _showSeeAllSheet(
    BuildContext context,
    WidgetRef ref,
    PresetState state,
    bool isEn,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Consumer(
          builder: (context, ref, _) {
            final currentState = ref.watch(presetStateProvider).value ?? state;
            final isProUser = ref.watch(isProUserProvider);
            final userPresets = currentState.presets.where((p) => !p.builtIn).toList();
            final builtInPresets = currentState.presets.where((p) => p.builtIn).toList();

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isEn ? 'All Presets' : 'Semua Preset',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close, size: 22),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          Text(
                            isEn ? 'Built-in Presets' : 'Preset Bawaan',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          const SizedBox(height: 4),
                          for (final p in builtInPresets)
                            ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                              leading: Icon(
                                currentState.activePresetId == p.id
                                    ? Icons.check_circle_rounded
                                    : Icons.star_outline_rounded,
                                color: currentState.activePresetId == p.id
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                              title: Text(p.nameFor(state.activeSettings.voiceLanguage),
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                '${p.rounds} rounds · ${p.roundSeconds ~/ 60}m work · ${p.restSeconds}s rest',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: p.isPro && !isProUser
                                  ? Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: Icon(
                                        Icons.lock_rounded,
                                        size: 18,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant
                                            .withValues(alpha: 0.5),
                                      ),
                                    )
                                  : null,
                              onTap: () {
                                Navigator.pop(context);
                                _handleSelectPreset(context, ref, currentState, p.id);
                              },
                            ),
                          if (userPresets.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              isEn ? 'My Presets' : 'Preset Saya',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            for (final p in userPresets)
                              ListTile(
                                dense: true,
                                visualDensity: VisualDensity.compact,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                                leading: Icon(
                                  currentState.activePresetId == p.id
                                      ? Icons.check_circle_rounded
                                      : Icons.tune_rounded,
                                  color: currentState.activePresetId == p.id
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(
                                  '${p.rounds} rounds · ${p.roundSeconds ~/ 60}m work · ${p.restSeconds}s rest',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: () async {
                                        final newName = await _promptPresetName(
                                          context,
                                          ref,
                                          state.activeSettings.voiceLanguage,
                                          initialName: p.name,
                                          excludeId: p.id,
                                        );
                                        if (newName != null && context.mounted) {
                                          await ref
                                              .read(presetStateProvider.notifier)
                                              .renameUserPreset(p.id, newName);
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(16),
                                      child: const Padding(
                                        padding: EdgeInsets.all(6),
                                        child: Icon(Icons.edit_outlined, size: 18),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (_) => AlertDialog(
                                            title: Text(isEn ? 'Delete Preset?' : 'Hapus Preset?'),
                                            content: Text(
                                              isEn
                                                  ? 'Are you sure you want to delete "${p.name}"?'
                                                  : 'Apakah kamu yakin ingin menghapus "${p.name}"?',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, false),
                                                child: Text(isEn ? 'Cancel' : 'Batal'),
                                              ),
                                              FilledButton(
                                                onPressed: () => Navigator.pop(context, true),
                                                child: Text(isEn ? 'Delete' : 'Hapus'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true && context.mounted) {
                                          await ref
                                              .read(presetStateProvider.notifier)
                                              .deleteUserPreset(p.id);
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(16),
                                      child: const Padding(
                                        padding: EdgeInsets.all(6),
                                        child: Icon(Icons.delete_outline, size: 18),
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.pop(context);
                                  _handleSelectPreset(context, ref, currentState, p.id);
                                },
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showReminderPicker(
      BuildContext context, WidgetRef ref, DrillSettings settings, bool isEn) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final currentSettings =
                ref.watch(settingsProvider).value ?? settings;
            final notifier = ref.read(settingsProvider.notifier);
            final scheme = Theme.of(context).colorScheme;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Drag Handle
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: scheme.outlineVariant.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isEn ? 'Workout Reminder' : 'Pengingat Latihan',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 16),

                      // Master Switch: Enable / Disable
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isEn ? 'Enable Reminder' : 'Aktifkan Pengingat',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    isEn
                                        ? 'Receive daily/weekly notifications to stay consistent.'
                                        : 'Terima notifikasi untuk menjaga konsistensi latihan.',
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
                        // Mode Switch: Custom time per day
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isEn ? 'Custom time per day' : 'Jam berbeda per hari',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      isEn
                                          ? 'Set different reminder time for each day.'
                                          : 'Atur jam pengingat khusus untuk tiap hari.',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: currentSettings.reminderCustomMode,
                                onChanged: (customMode) async {
                                  await notifier.change(
                                      (s) => s.copyWith(reminderCustomMode: customMode));
                                  setModalState(() {});
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          isEn ? 'Days & Time' : 'Jadwal Hari & Waktu',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // List 7 Days
                        Container(
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < currentSettings.reminderDays.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: scheme.outlineVariant.withValues(alpha: 0.3),
                                  ),
                                _buildDayTile(
                                  context: context,
                                  notifier: notifier,
                                  settings: currentSettings,
                                  dayConfig: currentSettings.reminderDays[i],
                                  isEn: isEn,
                                  setModalState: setModalState,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Save Reminder Button
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 50),
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            isEn ? 'SAVE REMINDER' : 'SIMPAN PENGINGAT',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDayTile({
    required BuildContext context,
    required SettingsNotifier notifier,
    required DrillSettings settings,
    required ReminderDayConfig dayConfig,
    required bool isEn,
    required StateSetter setModalState,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);

    final timeText = dayConfig.enabled
        ? '${dayConfig.hour.toString().padLeft(2, '0')}:${dayConfig.minute.toString().padLeft(2, '0')}'
        : '--:--';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Checkbox(
            value: dayConfig.enabled,
            activeColor: primaryColor,
            onChanged: (v) async {
              final updatedDays = settings.reminderDays.map((d) {
                if (d.day == dayConfig.day) {
                  return d.copyWith(enabled: v ?? false);
                }
                return d;
              }).toList();
              await notifier.change((s) => s.copyWith(reminderDays: updatedDays));
              setModalState(() {});
            },
          ),
          Expanded(
            child: Text(
              dayConfig.dayName(isEn),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: dayConfig.enabled ? scheme.onSurface : scheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
          InkWell(
            onTap: dayConfig.enabled
                ? () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: dayConfig.hour,
                        minute: dayConfig.minute,
                      ),
                    );
                    if (picked != null) {
                      if (!settings.reminderCustomMode) {
                        // In Same Time mode: update all active days!
                        final updatedDays = settings.reminderDays.map((d) {
                          if (d.enabled) {
                            return d.copyWith(hour: picked.hour, minute: picked.minute);
                          }
                          return d;
                        }).toList();
                        await notifier.change((s) => s.copyWith(
                              reminderHour: picked.hour,
                              reminderMinute: picked.minute,
                              reminderDays: updatedDays,
                            ));
                      } else {
                        // In Custom mode: update this day specifically!
                        final updatedDays = settings.reminderDays.map((d) {
                          if (d.day == dayConfig.day) {
                            return d.copyWith(hour: picked.hour, minute: picked.minute);
                          }
                          return d;
                        }).toList();
                        await notifier.change((s) => s.copyWith(reminderDays: updatedDays));
                      }
                      setModalState(() {});
                    }
                  }
                : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Text(
                    timeText,
                    style: TextStyle(
                      color: dayConfig.enabled ? primaryColor : scheme.onSurfaceVariant.withValues(alpha: 0.4),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: dayConfig.enabled ? primaryColor : scheme.onSurfaceVariant.withValues(alpha: 0.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
}

/// Kartu 1: Saved Presets dengan Chip Horizontal & Header Action "See all"
class _SavedPresetsCard extends ConsumerWidget {
  const _SavedPresetsCard({
    required this.presetState,
    required this.onSelectPreset,
    required this.onSeeAll,
    required this.isEn,
  });

  final PresetState presetState;
  final ValueChanged<String> onSelectPreset;
  final VoidCallback onSeeAll;
  final bool isEn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userPresets = presetState.presets.where((p) => !p.builtIn).toList();
    final builtInPresets = presetState.presets.where((p) => p.builtIn).toList();
    final isProUser = ref.watch(isProUserProvider);

    return _SectionCard(
      titleWidget: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SectionLabel(isEn ? 'Saved Presets' : 'Saved Presets'),
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                isEn ? 'See all' : 'See all',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
      children: [
        ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildPresetChip(
                  context,
                  id: 'quick-setup',
                  label: 'Quick Setup',
                ),
                const SizedBox(width: 8),
                _buildPresetChip(
                  context,
                  id: 'custom',
                  label: 'Custom',
                ),
                const SizedBox(width: 8),
                for (final p in userPresets) ...[
                  _buildPresetChip(
                    context,
                    id: p.id,
                    label: p.name,
                  ),
                  const SizedBox(width: 8),
                ],
                for (final p in builtInPresets) ...[
                  _buildPresetChip(
                    context,
                    id: p.id,
                    label: p.nameFor(presetState.activeSettings.voiceLanguage),
                    isPro: p.isPro,
                    isProUser: isProUser,
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPresetChip(
    BuildContext context, {
    required String id,
    required String label,
    bool isPro = false,
    bool isProUser = false,
  }) {
    final isSelected = presetState.activePresetId == id;
    final isLocked = isPro && !isProUser;
    final scheme = Theme.of(context).colorScheme;

    final textColor = isLocked
        ? scheme.onSurfaceVariant.withValues(alpha: 0.5)
        : (isSelected ? scheme.primary : scheme.onSurface);

    final lockIconColor = isLocked
        ? scheme.onSurfaceVariant.withValues(alpha: 0.5)
        : const Color(0xFFFFB300);

    return FilterChip(
      selected: isSelected,
      backgroundColor: isLocked ? scheme.surfaceContainerHighest.withValues(alpha: 0.4) : null,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
          if (isPro) ...[
            const SizedBox(width: 4),
            Icon(Icons.lock_rounded, size: 12, color: lockIconColor),
          ],
        ],
      ),
      showCheckmark: false,
      selectedColor: scheme.primary.withValues(alpha: 0.18),
      side: BorderSide(
        color: isLocked
            ? scheme.outlineVariant.withValues(alpha: 0.4)
            : (isSelected ? scheme.primary : scheme.outlineVariant),
      ),
      onSelected: (_) => onSelectPreset(id),
    );
  }
}

/// Kartu 2: Time & Rhythm (dengan Row Tiles Nilai Merah, Toggle, dan Action Buttons Dinamis)
class _TimeAndRhythmCard extends ConsumerWidget {
  const _TimeAndRhythmCard({
    required this.drillMode,
    required this.presetState,
    required this.presetNotifier,
    required this.isEn,
    required this.onShowProPaywall,
  });

  final DrillMode drillMode;
  final PresetState presetState;
  final PresetStateNotifier presetNotifier;
  final bool isEn;
  final VoidCallback onShowProPaywall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = presetState.activeSettings;
    final type = presetState.activeType;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Subtitle deskripsi dinamis
    Widget subtitleWidget;
    if (type == PresetType.quickSetup) {
      subtitleWidget = Text(
        isEn ? 'For this session only, can\'t be saved' : 'Khusus sesi ini, tidak dapat disimpan',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
    } else if (type == PresetType.custom) {
      if (presetState.sourceBuiltInName != null) {
        subtitleWidget = Row(
          children: [
            Expanded(
              child: Text(
                isEn
                    ? 'Changed from ${presetState.sourceBuiltInName}'
                    : 'Diubah dari ${presetState.sourceBuiltInName}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
            InkWell(
              onTap: () => presetNotifier.restoreBuiltIn(),
              child: Text(
                isEn ? 'Restore' : 'Pulihkan',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        );
      } else {
        subtitleWidget = Text(
          isEn
              ? 'Build your own and save it as a preset'
              : 'Buat dan simpan sebagai preset buatan sendiri',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        );
      }
    } else if (type == PresetType.builtIn) {
      subtitleWidget = Text(
        isEn ? 'Built-in preset' : 'Preset bawaan',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
    } else {
      // User Preset
      if (presetState.isEdited) {
        subtitleWidget = Text(
          isEn ? 'My preset · Edited, not saved yet' : 'Preset saya · Diubah, belum disimpan',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
        );
      } else {
        subtitleWidget = Text(
          isEn ? 'My preset' : 'Preset saya',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        );
      }
    }

    final roundsOptions = List.generate(20, (i) => i + 1); // 1 to 20
    final prepOptions = List.generate(31, (i) => i); // 0 to 30
    final comboPauseOptions = List.generate(20, (i) => (i + 1) * 0.5); // 0.5 to 10.0
    final punchGapOptions = List.generate(19, (i) => (2 + i) / 10.0); // 0.2 to 2.0

    return _SectionCard(
      title: drillMode == DrillMode.combo
          ? (isEn ? 'Time & Rhythm' : 'Waktu & Ritme')
          : (isEn ? 'Time Settings' : 'Pengaturan Timer'),
      subtitleWidget: subtitleWidget,
      children: [
        _ValueTile(
          label: isEn ? 'Rounds' : 'Jumlah ronde',
          valueText: '${s.rounds}',
          onTap: () {
            _showSingleValuePickerSheet<int>(
              context: context,
              title: isEn ? 'Rounds' : 'Jumlah ronde',
              initialValue: s.rounds,
              options: roundsOptions,
              formatVal: (val) => '$val',
              defaultValue: 3,
              isEn: isEn,
              onSave: (val) => presetNotifier.updateActiveSettings((st) => st.copyWith(rounds: val)),
            );
          },
        ),
        Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
        _ValueTile(
          label: isEn ? 'Round duration' : 'Durasi ronde',
          valueText: '${s.roundSeconds} sec',
          onTap: () {
            _showDoubleDurationPickerSheet(
              context: context,
              title: isEn ? 'Round duration' : 'Durasi ronde',
              initialSeconds: s.roundSeconds,
              minSeconds: 30,
              maxSeconds: 600,
              defaultSeconds: 180,
              isEn: isEn,
              onSave: (val) => presetNotifier.updateActiveSettings((st) => st.copyWith(roundSeconds: val)),
            );
          },
        ),
        Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
        _ValueTile(
          label: isEn ? 'Rest duration' : 'Durasi istirahat',
          valueText: '${s.restSeconds} sec',
          onTap: () {
            _showDoubleDurationPickerSheet(
              context: context,
              title: isEn ? 'Rest duration' : 'Durasi istirahat',
              initialSeconds: s.restSeconds,
              minSeconds: 0,
              maxSeconds: 180,
              defaultSeconds: 60,
              isEn: isEn,
              onSave: (val) => presetNotifier.updateActiveSettings((st) => st.copyWith(restSeconds: val)),
            );
          },
        ),
        Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
        _ValueTile(
          label: isEn ? 'Preparation time' : 'Waktu persiapan',
          valueText: '${s.prepSeconds} sec',
          onTap: () {
            _showSingleValuePickerSheet<int>(
              context: context,
              title: isEn ? 'Preparation time' : 'Waktu persiapan',
              initialValue: s.prepSeconds,
              options: prepOptions,
              formatVal: (val) => '$val sec',
              defaultValue: 5,
              isEn: isEn,
              onSave: (val) => presetNotifier.updateActiveSettings((st) => st.copyWith(prepSeconds: val)),
            );
          },
        ),
        if (drillMode == DrillMode.combo) ...[
          Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
          _ValueTile(
            label: isEn ? 'Pause between combos' : 'Jeda antar combo',
            valueText: '${s.comboPauseSeconds.toStringAsFixed(1)} sec',
            onTap: () {
              _showSingleValuePickerSheet<double>(
                context: context,
                title: isEn ? 'Pause between combos' : 'Jeda antar combo',
                initialValue: _round1(s.comboPauseSeconds),
                options: comboPauseOptions,
                formatVal: (val) => '${val.toStringAsFixed(1)} sec',
                defaultValue: 2.0,
                isEn: isEn,
                onSave: (val) => presetNotifier.updateActiveSettings((st) => st.copyWith(comboPauseSeconds: val)),
              );
            },
          ),
          Divider(height: 1, thickness: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
          _ValueTile(
            label: isEn ? 'Pause between punches' : 'Jeda antar pukulan',
            valueText: '${s.punchGapSeconds.toStringAsFixed(1)} sec',
            onTap: () {
              _showSingleValuePickerSheet<double>(
                context: context,
                title: isEn ? 'Pause between punches' : 'Jeda antar pukulan',
                initialValue: _round1(s.punchGapSeconds),
                options: punchGapOptions,
                formatVal: (val) => '${val.toStringAsFixed(1)} sec',
                defaultValue: 0.6,
                isEn: isEn,
                onSave: (val) => presetNotifier.updateActiveSettings((st) => st.copyWith(punchGapSeconds: val)),
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isEn ? 'Shuffle combos' : 'Acak combo'),
                      Text(
                        isEn
                            ? 'Randomize combo sequence each round for reflexes.'
                            : 'Acak urutan combo tiap ronde untuk melatih refleks.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: s.shuffle,
                  onChanged: (v) =>
                      presetNotifier.updateActiveSettings((st) => st.copyWith(shuffle: v)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),

        // Dynamic Action Buttons
        _buildActionButtons(context, ref),
      ],
    );
  }

  static double _round1(double v) => (v * 10).round() / 10;

  Future<void> _handleCreateUserPreset(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function(String name) action,
  ) async {
    final userPresetsCount = presetState.presets.where((p) => !p.builtIn).length;
    final isProUser = ref.read(isProUserProvider);

    if (!isProUser && userPresetsCount >= 2) {
      onShowProPaywall();
      return;
    }

    final name = await _promptName(context, isEn: isEn);
    if (name != null) {
      await action(name);
    }
  }

  Widget _buildActionButtons(BuildContext context, WidgetRef ref) {
    final type = presetState.activeType;
    final isEdited = presetState.isEdited;

    if (type == PresetType.quickSetup) {
      return OutlinedButton.icon(
        onPressed: () => presetNotifier.resetQuickSetup(),
        style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
        icon: const Icon(Icons.refresh, size: 18),
        label: Text(isEn ? 'Reset' : 'Reset'),
      );
    } else if (type == PresetType.custom) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => presetNotifier.resetCustom(),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(isEn ? 'Reset' : 'Reset'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _handleCreateUserPreset(
                context,
                ref,
                (name) => presetNotifier.saveAsPreset(name),
              ),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              label: Text(isEn ? 'Save as preset' : 'Simpan sebagai preset'),
            ),
          ),
        ],
      );
    } else if (type == PresetType.builtIn) {
      return FilledButton.icon(
        onPressed: () => _handleCreateUserPreset(
          context,
          ref,
          (name) => presetNotifier.duplicatePreset(name),
        ),
        style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
        icon: const Icon(Icons.copy_rounded, size: 18),
        label: Text(isEn ? 'Duplicate preset' : 'Duplikat preset'),
      );
    } else {
      // User Preset
      if (!isEdited) {
        return FilledButton.icon(
          onPressed: () => _handleCreateUserPreset(
            context,
            ref,
            (name) => presetNotifier.duplicatePreset(name),
          ),
          style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(isEn ? 'Duplicate preset' : 'Duplikat preset'),
        );
      } else {
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await presetNotifier.updateUserPreset();
                },
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                icon: const Icon(Icons.check, size: 18),
                label: Text(isEn ? 'Update preset' : 'Perbarui preset'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _handleCreateUserPreset(
                  context,
                  ref,
                  (name) => presetNotifier.saveAsPreset(name),
                ),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                label: Text(isEn ? 'Save as new' : 'Simpan sebagai baru'),
              ),
            ),
          ],
        );
      }
    }
  }

  Future<String?> _promptName(BuildContext context, {required bool isEn}) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _PresetNameInputDialog(language: presetState.activeSettings.voiceLanguage),
    );
    return name;
  }
}

enum _UnsavedAction { save, discard, cancel }

class _UnsavedChangesDialog extends StatelessWidget {
  const _UnsavedChangesDialog({required this.isEn});

  final bool isEn;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEn ? 'Unsaved Changes' : 'Perubahan Belum Disimpan'),
      content: Text(
        isEn
            ? 'You have unsaved changes in your current preset. Do you want to save or discard them before switching?'
            : 'Kamu memiliki perubahan yang belum disimpan. Ingin menyimpan atau membuang perubahan?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, _UnsavedAction.cancel),
          child: Text(isEn ? 'Cancel' : 'Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _UnsavedAction.discard),
          child: Text(isEn ? 'Discard' : 'Buang'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _UnsavedAction.save),
          child: Text(isEn ? 'Save' : 'Simpan'),
        ),
      ],
    );
  }
}

class _PresetNameInputDialog extends StatefulWidget {
  const _PresetNameInputDialog({
    required this.language,
    this.initialName,
    this.excludeId,
  });

  final VoiceLanguage language;
  final String? initialName;
  final String? excludeId;

  @override
  State<_PresetNameInputDialog> createState() => _PresetNameInputDialogState();
}

class _PresetNameInputDialogState extends State<_PresetNameInputDialog> {
  late final TextEditingController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.language == VoiceLanguage.english;
    return Consumer(
      builder: (context, ref, _) {
        final notifier = ref.read(presetStateProvider.notifier);

        return AlertDialog(
          title: Text(widget.initialName == null
              ? (isEn ? 'Save Preset' : 'Simpan Preset')
              : (isEn ? 'Rename Preset' : 'Ubah Nama Preset')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: isEn ? 'Preset Name' : 'Nama Preset',
                  errorText: _errorMessage,
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(isEn ? 'Cancel' : 'Batal'),
            ),
            FilledButton(
              onPressed: () {
                final err = notifier.validatePresetName(
                  _controller.text,
                  excludePresetId: widget.excludeId,
                );
                if (err != null) {
                  setState(() => _errorMessage = err);
                } else {
                  Navigator.pop(context, _controller.text.trim());
                }
              },
              child: Text(isEn ? 'Save' : 'Simpan'),
            ),
          ],
        );
      },
    );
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
  const _SectionCard({
    required this.children,
    this.title,
    this.titleWidget,
    this.subtitleWidget,
  });

  final String? title;
  final Widget? titleWidget;
  final Widget? subtitleWidget;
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
          if (titleWidget != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 2),
              child: titleWidget!,
            ),
            if (subtitleWidget != null) ...[
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: subtitleWidget!,
              ),
            ],
            const SizedBox(height: 10),
          ] else if (title != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 2),
              child: _SectionLabel(title!),
            ),
            if (subtitleWidget != null) ...[
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: subtitleWidget!,
              ),
            ],
            const SizedBox(height: 10),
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

String formatClock(Duration d) {
  final totalSeconds = (d.inMilliseconds / 1000).ceil();
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '${totalSeconds ~/ 60}:$seconds';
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

class _ValueTile extends StatelessWidget {
  const _ValueTile({
    required this.label,
    required this.valueText,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
            ),
            Text(
              valueText,
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showSingleValuePickerSheet<T extends num>({
  required BuildContext context,
  required String title,
  required T initialValue,
  required List<T> options,
  required String Function(T val) formatVal,
  required ValueChanged<T> onSave,
  required T defaultValue,
  required bool isEn,
}) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final isDark = theme.brightness == Brightness.dark;
  final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);

  int selectedIndex = options.indexOf(initialValue);
  if (selectedIndex < 0) selectedIndex = 0;

  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 160,
                    child: CupertinoPicker(
                      itemExtent: 44,
                      scrollController: FixedExtentScrollController(initialItem: selectedIndex),
                      selectionOverlay: Container(
                        decoration: BoxDecoration(
                          border: Border.symmetric(
                            horizontal: BorderSide(
                              color: primaryColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      onSelectedItemChanged: (idx) {
                        setModalState(() {
                          selectedIndex = idx;
                        });
                      },
                      children: [
                        for (var i = 0; i < options.length; i++)
                          Center(
                            child: Text(
                              formatVal(options[i]),
                              style: TextStyle(
                                fontSize: i == selectedIndex ? 28 : 22,
                                fontWeight: i == selectedIndex ? FontWeight.w800 : FontWeight.w500,
                                color: i == selectedIndex
                                    ? primaryColor
                                    : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onSave(options[selectedIndex]);
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      child: Text(
                        isEn ? 'Save' : 'Simpan',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

void _showDoubleDurationPickerSheet({
  required BuildContext context,
  required String title,
  required int initialSeconds,
  required ValueChanged<int> onSave,
  required int defaultSeconds,
  required bool isEn,
  int minSeconds = 0,
  int maxSeconds = 600,
}) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final isDark = theme.brightness == Brightness.dark;
  final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);

  int selectedMinutes = initialSeconds ~/ 60;
  int selectedSeconds = initialSeconds % 60;

  final minutesOptions = List.generate(11, (i) => i);
  final secondsOptions = List.generate(60, (i) => i);

  int minIndex = minutesOptions.indexOf(selectedMinutes).clamp(0, minutesOptions.length - 1);
  int secIndex = secondsOptions.indexOf(selectedSeconds).clamp(0, secondsOptions.length - 1);

  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 160,
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoPicker(
                            itemExtent: 44,
                            scrollController: FixedExtentScrollController(initialItem: minIndex),
                            selectionOverlay: Container(
                              decoration: BoxDecoration(
                                border: Border.symmetric(
                                  horizontal: BorderSide(
                                    color: primaryColor,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            onSelectedItemChanged: (idx) {
                              setModalState(() {
                                minIndex = idx;
                              });
                            },
                            children: [
                              for (var i = 0; i < minutesOptions.length; i++)
                                Center(
                                  child: Text(
                                    '${minutesOptions[i]}',
                                    style: TextStyle(
                                      fontSize: i == minIndex ? 28 : 22,
                                      fontWeight: i == minIndex ? FontWeight.w800 : FontWeight.w500,
                                      color: i == minIndex
                                          ? primaryColor
                                          : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          ':',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: primaryColor,
                          ),
                        ),
                        Expanded(
                          child: CupertinoPicker(
                            itemExtent: 44,
                            scrollController: FixedExtentScrollController(initialItem: secIndex),
                            selectionOverlay: Container(
                              decoration: BoxDecoration(
                                border: Border.symmetric(
                                  horizontal: BorderSide(
                                    color: primaryColor,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            onSelectedItemChanged: (idx) {
                              setModalState(() {
                                secIndex = idx;
                              });
                            },
                            children: [
                              for (var i = 0; i < secondsOptions.length; i++)
                                Center(
                                  child: Text(
                                    '${secondsOptions[i]}',
                                    style: TextStyle(
                                      fontSize: i == secIndex ? 28 : 22,
                                      fontWeight: i == secIndex ? FontWeight.w800 : FontWeight.w500,
                                      color: i == secIndex
                                          ? primaryColor
                                          : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final total = (minutesOptions[minIndex] * 60) + secondsOptions[secIndex];
                        final clamped = total.clamp(minSeconds, maxSeconds);
                        Navigator.pop(context);
                        onSave(clamped);
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      child: Text(
                        isEn ? 'Save' : 'Simpan',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
