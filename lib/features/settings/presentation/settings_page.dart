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
    return SafeArea(
      child: settings.when(
        data: (s) => _SettingsForm(settings: s),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Gagal memuat pengaturan: $error')),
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Pengaturan', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        _SectionTitle('Preset'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in presets)
              InputChip(
                label: Text(preset.name),
                onPressed: () => notifier.applyPreset(preset),
                onDeleted: preset.builtIn
                    ? null
                    : () => ref.read(presetsProvider.notifier).remove(preset.id),
              ),
            ActionChip(
              avatar: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Simpan sebagai preset'),
              onPressed: () => _savePreset(context, ref, settings),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionTitle('Waktu'),
        _SliderTile(
          label: 'Jumlah ronde',
          valueText: '${settings.rounds}',
          value: settings.rounds.toDouble(),
          min: 1,
          max: 20,
          divisions: 19,
          onChanged: (v) => notifier.change((s) => s.copyWith(rounds: v.round())),
        ),
        _SliderTile(
          label: 'Durasi ronde',
          valueText: '${settings.roundSeconds} detik',
          value: settings.roundSeconds.toDouble(),
          min: 30,
          max: 600,
          divisions: 57,
          onChanged: (v) => notifier.change((s) => s.copyWith(roundSeconds: v.round())),
        ),
        _SliderTile(
          label: 'Istirahat',
          valueText: '${settings.restSeconds} detik',
          value: settings.restSeconds.toDouble(),
          min: 0,
          max: 180,
          divisions: 36,
          onChanged: (v) => notifier.change((s) => s.copyWith(restSeconds: v.round())),
        ),
        _SectionTitle('Ritme'),
        _SliderTile(
          label: 'Jeda antar combo',
          valueText: '${settings.comboPauseSeconds.toStringAsFixed(1)} detik',
          value: settings.comboPauseSeconds,
          min: 0.5,
          max: 10,
          divisions: 19,
          onChanged: (v) => notifier.change((s) => s.copyWith(comboPauseSeconds: _round1(v))),
        ),
        _SliderTile(
          label: 'Jeda antar pukulan',
          valueText: '${settings.punchGapSeconds.toStringAsFixed(1)} detik',
          value: settings.punchGapSeconds,
          min: 0.2,
          max: 2,
          divisions: 18,
          onChanged: (v) => notifier.change((s) => s.copyWith(punchGapSeconds: _round1(v))),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Acak urutan combo'),
          value: settings.shuffle,
          onChanged: (v) => notifier.change((s) => s.copyWith(shuffle: v)),
        ),
        _SectionTitle('Suara'),
        _SliderTile(
          label: 'Kecepatan suara',
          valueText: '${settings.speechRate.toStringAsFixed(1)}x',
          value: settings.speechRate,
          min: 0.7,
          max: 1.8,
          divisions: 11,
          onChanged: (v) => notifier.change((s) => s.copyWith(speechRate: _round1(v))),
        ),
        const SizedBox(height: 8),
        SegmentedButton<VoiceLanguage>(
          segments: const [
            ButtonSegment(value: VoiceLanguage.english, label: Text('English')),
            ButtonSegment(value: VoiceLanguage.indonesian, label: Text('Indonesia')),
          ],
          selected: {settings.voiceLanguage},
          onSelectionChanged: (v) => notifier.change((s) => s.copyWith(voiceLanguage: v.first)),
        ),
        _SectionTitle('Kuda-kuda'),
        SegmentedButton<Stance>(
          segments: const [
            ButtonSegment(value: Stance.orthodox, label: Text('Orthodox')),
            ButtonSegment(value: Stance.southpaw, label: Text('Southpaw')),
          ],
          selected: {settings.stance},
          onSelectionChanged: (v) => notifier.change((s) => s.copyWith(stance: v.first)),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  static double _round1(double v) => (v * 10).round() / 10;

  Future<void> _savePreset(BuildContext context, WidgetRef ref, DrillSettings current) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _PresetNameDialog(),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(presetsProvider.notifier).saveFrom(current, name);
  }
}

class _PresetNameDialog extends StatefulWidget {
  const _PresetNameDialog();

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
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Simpan preset'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama preset'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, _controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
        ),
      );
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
