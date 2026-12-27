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
    final lang = settings.voiceLanguage;
    final isEn = lang == VoiceLanguage.english;

    final reminderTimeText =
        '${settings.reminderHour.toString().padLeft(2, '0')}:${settings.reminderMinute.toString().padLeft(2, '0')}';
    final reminderValueText = settings.reminderEnabled
        ? tr(lang, en: 'On ($reminderTimeText)', id: 'Aktif ($reminderTimeText)', es: 'Activado ($reminderTimeText)', ja: 'オン ($reminderTimeText)', fr: 'Activé ($reminderTimeText)')
        : tr(lang, en: 'Off', id: 'Mati', es: 'Desactivado', ja: 'オフ', fr: 'Désactivé');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        Text(
          tr(lang, en: 'Settings', id: 'Pengaturan', es: 'Ajustes', ja: '設定', fr: 'Réglages'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(
          tr(
            lang,
            en: 'Adjust drill, rhythm, and voice coach settings.',
            id: 'Sesuaikan drill, ritme, dan pelatih suara kamu.',
            es: 'Ajusta la configuración de entrenamiento, ritmo y entrenador.',
            ja: 'ドリル、リズム、ボイスコーチの設定を調整します。',
            fr: 'Ajustez les paramètres d\'entraînement, de rythme et de coach vocal.',
          ),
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
                title: tr(lang, en: 'Workout Reminder', id: 'Pengingat Latihan', es: 'Recordatorio', ja: 'リマインダー', fr: 'Rappel'),
                valueText: reminderValueText,
                onTap: () => _showReminderPicker(context, ref, settings, lang),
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
                title: tr(lang, en: 'Theme', id: 'Tampilan', es: 'Tema', ja: 'テーマ', fr: 'Thème'),
                valueText: switch (themeMode) {
                  ThemeMode.system => tr(lang, en: 'System', id: 'Sistem', es: 'Sistema', ja: 'システム', fr: 'Système'),
                  ThemeMode.light => tr(lang, en: 'Light', id: 'Terang', es: 'Claro', ja: 'ライト', fr: 'Clair'),
                  ThemeMode.dark => tr(lang, en: 'Dark', id: 'Gelap', es: 'Oscuro', ja: 'ダーク', fr: 'Sombre'),
                },
                onTap: () => _showThemePicker(context, ref, themeMode, lang),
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
                title: tr(lang, en: 'Language', id: 'Bahasa', es: 'Idioma', ja: '言語', fr: 'Langue'),
                valueText: settings.voiceLanguage.displayName,
                onTap: () => _showLanguagePicker(context, ref, settings.voiceLanguage, lang),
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
                title: tr(lang, en: 'About', id: 'Tentang', es: 'Acerca de', ja: 'アプリについて', fr: 'À propos'),
                valueText: 'v1.2.0',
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
            onSeeAll: () => _showSeeAllSheet(context, ref, presetState, lang),
            lang: lang,
          ),
          const SizedBox(height: 16),
          _TimeAndRhythmCard(
            drillMode: drillMode,
            presetState: presetState,
            presetNotifier: presetNotifier,
            lang: lang,
            onShowProPaywall: () => _showProPaywall(context, ref, lang),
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
                    title: tr(lang, en: 'Timer Settings', id: 'Pengaturan Timer', es: 'Ajustes de Temporizador', ja: 'タイマー設定', fr: 'Paramètres Minuteur'),
                    children: [
                      _ValueTile(
                        label: tr(lang, en: 'Rounds', id: 'Jumlah ronde', es: 'Rondas', ja: 'ラウンド', fr: 'Rounds'),
                        valueText: '${settings.timerRounds}',
                        onTap: () {
                          _showSingleValuePickerSheet<int>(
                            context: context,
                            title: tr(lang, en: 'Rounds', id: 'Jumlah ronde', es: 'Rondas', ja: 'ラウンド', fr: 'Rounds'),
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
                        label: tr(lang, en: 'Round duration', id: 'Durasi ronde', es: 'Duración de ronda', ja: 'ラウンド時間', fr: 'Durée du round'),
                        valueText: '${settings.timerRoundSeconds} sec',
                        onTap: () {
                          _showDoubleDurationPickerSheet(
                            context: context,
                            title: tr(lang, en: 'Round duration', id: 'Durasi ronde', es: 'Duración de ronda', ja: 'ラウンド時間', fr: 'Durée du round'),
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
                        label: tr(lang, en: 'Rest duration', id: 'Istirahat', es: 'Duración de descanso', ja: '休憩時間', fr: 'Durée de repos'),
                        valueText: '${settings.timerRestSeconds} sec',
                        onTap: () {
                          _showDoubleDurationPickerSheet(
                            context: context,
                            title: tr(lang, en: 'Rest duration', id: 'Istirahat', es: 'Duración de descanso', ja: '休憩時間', fr: 'Durée de repos'),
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
                        label: tr(lang, en: 'Preparation time', id: 'Waktu persiapan', es: 'Tiempo de preparación', ja: '準備時間', fr: 'Temps de préparation'),
                        valueText: '${settings.timerPrepSeconds} sec',
                        onTap: () {
                          _showSingleValuePickerSheet<int>(
                            context: context,
                            title: tr(lang, en: 'Preparation time', id: 'Waktu persiapan', es: 'Tiempo de preparación', ja: '準備時間', fr: 'Temps de préparation'),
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
            title: tr(lang, en: 'Voice & Stance', id: 'Suara & Kuda-kuda', es: 'Voz y Postura', ja: '音声とスタンス', fr: 'Voix et Posture'),
            children: [
              _ValueTile(
                label: tr(lang, en: 'Speech rate', id: 'Kecepatan suara', es: 'Velocidad de voz', ja: '音声速度', fr: 'Vitesse vocale'),
                valueText: '${settings.speechRate.toStringAsFixed(1)}x',
                onTap: () {
                  final speechRateOptions = List.generate(
                    12,
                    (i) => (7 + i) / 10.0,
                  ); // 0.7 to 1.8

                  _showSingleValuePickerSheet<double>(
                    context: context,
                    title: tr(lang, en: 'Speech rate', id: 'Kecepatan suara', es: 'Velocidad de voz', ja: '音声速度', fr: 'Vitesse vocale'),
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
              _SectionLabel(tr(lang, en: 'Stance', id: 'Kuda-kuda', es: 'Postura', ja: 'スタンス', fr: 'Posture')),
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
    final lang = state.activeSettings.voiceLanguage;
    final isEn = lang == VoiceLanguage.english;

    if (targetPreset.isPro && !isProUser) {
      _showProPaywall(context, ref, lang);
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

  void _showProPaywall(BuildContext context, WidgetRef ref, VoiceLanguage lang) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? const Color(0xFFFF4B4B) : const Color(0xFFD00000);
    final isEn = lang == VoiceLanguage.english;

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
    VoiceLanguage lang,
  ) {
    final isEn = lang == VoiceLanguage.english;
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
      BuildContext context, WidgetRef ref, DrillSettings settings, VoiceLanguage lang) {
    final isEn = lang == VoiceLanguage.english;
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
              dayConfig.dayName(settings.voiceLanguage),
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

  void _showThemePicker(BuildContext context, WidgetRef ref, ThemeMode current, VoiceLanguage lang) {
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
                    tr(lang, en: 'Select Theme', id: 'Pilih Tampilan', es: 'Seleccionar Tema', ja: 'テーマを選択', fr: 'Choisir le Thème'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.brightness_auto_outlined),
                  title: Text(tr(lang, en: 'System', id: 'Sistem', es: 'Sistema', ja: 'システム', fr: 'Système')),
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
                  title: Text(tr(lang, en: 'Light', id: 'Terang', es: 'Claro', ja: 'ライト', fr: 'Clair')),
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
                  title: Text(tr(lang, en: 'Dark', id: 'Gelap', es: 'Oscuro', ja: 'ダーク', fr: 'Sombre')),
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

  void _showLanguagePicker(BuildContext context, WidgetRef ref, VoiceLanguage current, VoiceLanguage lang) {
    final isEn = lang == VoiceLanguage.english;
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
                for (final lang in VoiceLanguage.values)
                  ListTile(
                    leading: const Icon(Icons.language_rounded),
                    title: Text(lang.displayName),
                    trailing: current == lang
                        ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                        : null,
                    onTap: () {
                      notifier.change((s) => s.copyWith(voiceLanguage: lang));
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
    required this.lang,
  });

  final PresetState presetState;
  final ValueChanged<String> onSelectPreset;
  final VoidCallback onSeeAll;
  final VoiceLanguage lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userPresets = presetState.presets.where((p) => !p.builtIn).toList();
    final builtInPresets = presetState.presets.where((p) => p.builtIn).toList();
    final isProUser = ref.watch(isProUserProvider);

    return _SectionCard(
      titleWidget: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SectionLabel(tr(lang, en: 'Saved Presets', id: 'Preset Tersimpan', es: 'Presets Guardados', ja: '保存されたプリセット', fr: 'Préréglages Enregistrés')),
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                tr(lang, en: 'See all', id: 'Lihat semua', es: 'Ver todo', ja: 'すべて見る', fr: 'Voir tout'),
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
                  label: tr(lang, en: 'Quick Setup', id: 'Quick Setup', es: 'Ajuste Rápido', ja: 'クイック設定', fr: 'Configuration Rapide'),
                ),
                const SizedBox(width: 8),
                _buildPresetChip(
                  context,
                  id: 'custom',
                  label: tr(lang, en: 'Custom', id: 'Custom', es: 'Personalizado', ja: 'カスタム', fr: 'Personnalisé'),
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
                    label: p.nameFor(lang),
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
    required this.lang,
    required this.onShowProPaywall,
  });

  final DrillMode drillMode;
  final PresetState presetState;
  final PresetStateNotifier presetNotifier;
  final VoiceLanguage lang;
  final VoidCallback onShowProPaywall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = presetState.activeSettings;
    final type = presetState.activeType;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isEn = lang == VoiceLanguage.english;

    // Subtitle deskripsi dinamis
    Widget subtitleWidget;
    if (type == PresetType.quickSetup) {
      subtitleWidget = Text(
        tr(lang, en: 'For this session only, can\'t be saved', id: 'Khusus sesi ini, tidak dapat disimpan', es: 'Solo para esta sesión, no se puede guardar', ja: 'このセッションのみ。保存できません', fr: 'Uniquement pour cette session, ne peut être enregistré'),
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
                tr(lang, en: 'Changed from ${presetState.sourceBuiltInName}', id: 'Diubah dari ${presetState.sourceBuiltInName}', es: 'Cambiado de ${presetState.sourceBuiltInName}', ja: '${presetState.sourceBuiltInName} から変更', fr: 'Modifié depuis ${presetState.sourceBuiltInName}'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
            InkWell(
              onTap: () => presetNotifier.restoreBuiltIn(),
              child: Text(
                tr(lang, en: 'Restore', id: 'Pulihkan', es: 'Restaurar', ja: '復元', fr: 'Restaurer'),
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
          tr(lang, en: 'Build your own and save it as a preset', id: 'Buat dan simpan sebagai preset buatan sendiri', es: 'Crea el tuyo y guárdalo como preset', ja: '自分好みに設定してプリセット保存', fr: 'Créez le vôtre et enregistrez-le'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        );
      }
    } else if (type == PresetType.builtIn) {
      subtitleWidget = Text(
        tr(lang, en: 'Built-in preset', id: 'Preset bawaan', es: 'Preset integrado', ja: '内蔵プリセット', fr: 'Préréglage intégré'),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
    } else {
      // User Preset
      if (presetState.isEdited) {
        subtitleWidget = Text(
          tr(lang, en: 'My preset · Edited, not saved yet', id: 'Preset saya · Diubah, belum disimpan', es: 'Mi preset · Editado, aún no guardado', ja: 'マイプリセット · 編集済み未保存', fr: 'Mon préréglage · Modifié, pas encore enregistré'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
        );
      } else {
        subtitleWidget = Text(
          tr(lang, en: 'My preset', id: 'Preset saya', es: 'Mi preset', ja: 'マイプリセット', fr: 'Mon préréglage'),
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
          ? tr(lang, en: 'Time & Rhythm', id: 'Waktu & Ritme', es: 'Tiempo y Ritmo', ja: '時間とリズム', fr: 'Temps et Rythme')
          : tr(lang, en: 'Time Settings', id: 'Pengaturan Timer', es: 'Ajustes de Temporizador', ja: 'タイマー設定', fr: 'Paramètres Minuteur'),
      subtitleWidget: subtitleWidget,
      children: [
        _ValueTile(
          label: tr(lang, en: 'Rounds', id: 'Jumlah ronde', es: 'Rondas', ja: 'ラウンド', fr: 'Rounds'),
          valueText: '${s.rounds}',
          onTap: () {
            _showSingleValuePickerSheet<int>(
              context: context,
              title: tr(lang, en: 'Rounds', id: 'Jumlah ronde', es: 'Rondas', ja: 'ラウンド', fr: 'Rounds'),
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
          label: tr(lang, en: 'Round duration', id: 'Durasi ronde', es: 'Duración de ronda', ja: 'ラウンド時間', fr: 'Durée du round'),
          valueText: '${s.roundSeconds} sec',
          onTap: () {
            _showDoubleDurationPickerSheet(
              context: context,
              title: tr(lang, en: 'Round duration', id: 'Durasi ronde', es: 'Duración de ronda', ja: 'ラウンド時間', fr: 'Durée du round'),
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
          label: tr(lang, en: 'Rest duration', id: 'Durasi istirahat', es: 'Duración de descanso', ja: '休憩時間', fr: 'Durée de repos'),
          valueText: '${s.restSeconds} sec',
          onTap: () {
            _showDoubleDurationPickerSheet(
              context: context,
              title: tr(lang, en: 'Rest duration', id: 'Durasi istirahat', es: 'Duración de descanso', ja: '休憩時間', fr: 'Durée de repos'),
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
          label: tr(lang, en: 'Preparation time', id: 'Waktu persiapan', es: 'Tiempo de preparación', ja: '準備時間', fr: 'Temps de préparation'),
          valueText: '${s.prepSeconds} sec',
          onTap: () {
            _showSingleValuePickerSheet<int>(
              context: context,
              title: tr(lang, en: 'Preparation time', id: 'Waktu persiapan', es: 'Tiempo de preparación', ja: '準備時間', fr: 'Temps de préparation'),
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
            label: tr(lang, en: 'Pause between combos', id: 'Jeda antar combo', es: 'Pausa entre combos', ja: 'コンボ間のポーズ', fr: 'Pause entre combos'),
            valueText: '${s.comboPauseSeconds.toStringAsFixed(1)} sec',
            onTap: () {
              _showSingleValuePickerSheet<double>(
                context: context,
                title: tr(lang, en: 'Pause between combos', id: 'Jeda antar combo', es: 'Pausa entre combos', ja: 'コンボ間のポーズ', fr: 'Pause entre combos'),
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
            label: tr(lang, en: 'Pause between punches', id: 'Jeda antar pukulan', es: 'Pausa entre golpes', ja: 'パンチ間のポーズ', fr: 'Pause entre coups'),
            valueText: '${s.punchGapSeconds.toStringAsFixed(1)} sec',
            onTap: () {
              _showSingleValuePickerSheet<double>(
                context: context,
                title: tr(lang, en: 'Pause between punches', id: 'Jeda antar pukulan', es: 'Pausa entre golpes', ja: 'パンチ間のポーズ', fr: 'Pause entre coups'),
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
                      Text(tr(lang, en: 'Shuffle combos', id: 'Acak combo', es: 'Mezclar combos', ja: 'コンボをシャッフル', fr: 'Mélanger les combos')),
                      Text(
                        tr(
                          lang,
                          en: 'Randomize combo sequence each round for reflexes.',
                          id: 'Acak urutan combo tiap ronde untuk melatih refleks.',
                          es: 'Aleatoriza la secuencia de combos cada ronda para reflejos.',
                          ja: '反射神経のために各ラウンドでコンボシーケンスをランダム化。',
                          fr: 'Randomisez la séquence de combos à chaque round pour les réflexes.',
                        ),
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
        _buildActionButtons(context, ref, lang),
      ],
    );
  }

  static double _round1(double v) => (v * 10).round() / 10;

  Future<void> _handleCreateUserPreset(
    BuildContext context,
    WidgetRef ref,
    VoiceLanguage lang,
    Future<void> Function(String name) action,
  ) async {
    final userPresetsCount = presetState.presets.where((p) => !p.builtIn).length;
    final isProUser = ref.read(isProUserProvider);

    if (!isProUser && userPresetsCount >= 2) {
      onShowProPaywall();
      return;
    }

    final name = await _promptName(context, lang: lang);
    if (name != null) {
      await action(name);
    }
  }

  Widget _buildActionButtons(BuildContext context, WidgetRef ref, VoiceLanguage lang) {
    final type = presetState.activeType;
    final isEdited = presetState.isEdited;

    if (type == PresetType.quickSetup) {
      return OutlinedButton.icon(
        onPressed: () => presetNotifier.resetQuickSetup(),
        style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
        icon: const Icon(Icons.refresh, size: 18),
        label: Text(tr(lang, en: 'Reset', id: 'Reset', es: 'Restablecer', ja: 'リセット', fr: 'Réinitialiser')),
      );
    } else if (type == PresetType.custom) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => presetNotifier.resetCustom(),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(tr(lang, en: 'Reset', id: 'Reset', es: 'Restablecer', ja: 'リセット', fr: 'Réinitialiser')),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _handleCreateUserPreset(
                context,
                ref,
                lang,
                (name) => presetNotifier.saveAsPreset(name),
              ),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              label: Text(tr(lang, en: 'Save as preset', id: 'Simpan sebagai preset', es: 'Guardar como preset', ja: 'プリセットとして保存', fr: 'Enregistrer sous forme de préréglage')),
            ),
          ),
        ],
      );
    } else if (type == PresetType.builtIn) {
      return FilledButton.icon(
        onPressed: () => _handleCreateUserPreset(
          context,
          ref,
          lang,
          (name) => presetNotifier.duplicatePreset(name),
        ),
        style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
        icon: const Icon(Icons.copy_rounded, size: 18),
        label: Text(tr(lang, en: 'Duplicate preset', id: 'Duplikat preset', es: 'Duplicar preset', ja: 'プリセットを複製', fr: 'Dupliquer le préréglage')),
      );
    } else {
      // User Preset
      if (!isEdited) {
        return FilledButton.icon(
          onPressed: () => _handleCreateUserPreset(
            context,
            ref,
            lang,
            (name) => presetNotifier.duplicatePreset(name),
          ),
          style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(tr(lang, en: 'Duplicate preset', id: 'Duplikat preset', es: 'Duplicar preset', ja: 'プリセットを複製', fr: 'Dupliquer le préréglage')),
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
                label: Text(tr(lang, en: 'Update preset', id: 'Perbarui preset', es: 'Actualizar preset', ja: 'プリセットを更新', fr: 'Mettre à jour le préréglage')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _handleCreateUserPreset(
                  context,
                  ref,
                  lang,
                  (name) => presetNotifier.saveAsPreset(name),
                ),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                label: Text(tr(lang, en: 'Save as new', id: 'Simpan sebagai baru', es: 'Guardar como nuevo', ja: '新規保存', fr: 'Enregistrer sous un nouveau préréglage')),
              ),
            ),
          ],
        );
      }
    }
  }

  Future<String?> _promptName(BuildContext context, {required VoiceLanguage lang}) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _PresetNameInputDialog(language: lang),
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
