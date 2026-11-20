import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/domain/entities/preset.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
        const SizedBox(height: 12),
        // Tampilan: mode terang / gelap / ikut sistem (di atas tab Combo / Timer).
        _SectionCard(
          title: isEn ? 'Appearance' : 'Tampilan',
          children: [
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(isEn ? 'System' : 'Sistem')),
                ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(isEn ? 'Light' : 'Terang')),
                ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(isEn ? 'Dark' : 'Gelap')),
              ],
              selected: {themeMode},
              onSelectionChanged: (mode) =>
                  ref.read(themeModeProvider.notifier).setMode(mode.first),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Bahasa: kartu tersendiri di bawah Tampilan dan di atas tab Combo / Timer.
        _SectionCard(
          title: isEn ? 'Language' : 'Bahasa',
          children: [
            SegmentedButton<VoiceLanguage>(
              segments: const [
                ButtonSegment(
                    value: VoiceLanguage.english, label: Text('English')),
                ButtonSegment(
                    value: VoiceLanguage.indonesian,
                    label: Text('Indonesia')),
              ],
              selected: {settings.voiceLanguage},
              onSelectionChanged: (v) =>
                  notifier.change((s) => s.copyWith(voiceLanguage: v.first)),
            ),
          ],
        ),
        const SizedBox(height: 14),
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
        // const SizedBox(height: 100),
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
            ],
          ),
        const SizedBox(height: 10),
        // Vibrasi (kedua mode).
        _SectionCard(
          title: isEn ? 'Vibration' : 'Vibrasi',
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                        Text(isEn ? 'Haptic feedback' : 'Getaran'),
                        Text(
                          isEn
                              ? 'Vibrate on punch changes and rounds.'
                              : 'Getar saat pergantian pukulan dan ronde.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: settings.vibration,
                    onChanged: (v) =>
                        notifier.change((s) => s.copyWith(vibration: v)),
                  ),
                ],
              ),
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
              SegmentedButton<Stance>(
                segments: const [
                  ButtonSegment(
                      value: Stance.orthodox, label: Text('Orthodox')),
                  ButtonSegment(
                      value: Stance.southpaw, label: Text('Southpaw')),
                ],
                selected: {settings.stance},
                onSelectionChanged: (v) =>
                    notifier.change((s) => s.copyWith(stance: v.first)),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  static double _round1(double v) => (v * 10).round() / 10;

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
    final onPrimaryColor = isDark ? const Color(0xFF2B0505) : Colors.white;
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
