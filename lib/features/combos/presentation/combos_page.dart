import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/usecases/add_combo.dart';
import 'package:combo_caller/features/combos/presentation/combo_providers.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CombosPage extends ConsumerStatefulWidget {
  const CombosPage({super.key});

  @override
  ConsumerState<CombosPage> createState() => _CombosPageState();
}

class _CombosPageState extends ConsumerState<CombosPage> {
  final _input = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    try {
      await ref.read(comboListProvider.notifier).add(_input.text);
      if (!mounted) return;
      _input.clear();
      setState(() => _error = null);
    } on InvalidComboException {
      if (!mounted) return;
      setState(() => _error = 'Pakai angka 1-6, atau S, R, B. Contoh: 1-1-2');
    }
  }

  @override
  Widget build(BuildContext context) {
    final combos = ref.watch(comboListProvider);
    final stance = ref.watch(settingsProvider).value?.stance ?? Stance.orthodox;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Combo', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: InputDecoration(
                      labelText: 'Urutan combo',
                      hintText: 'Contoh: 1-1-2',
                      errorText: _error,
                      border: const OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.characters,
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _add, child: const Text('Tambah')),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '1 jab, 2 cross, 3 hook depan, 4 hook belakang, 5 uppercut depan, '
              '6 uppercut belakang. S slip, R roll, B block.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: combos.when(
                data: (list) => _ComboList(combos: list, stance: stance),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(child: Text('Gagal memuat combo: $error')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComboList extends ConsumerWidget {
  const _ComboList({required this.combos, required this.stance});

  final List<Combo> combos;
  final Stance stance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(comboListProvider.notifier);
    return ListView.separated(
      itemCount: combos.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final combo = combos[index];
        return Dismissible(
          key: ValueKey(combo.id),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Theme.of(context).colorScheme.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete),
          ),
          onDismissed: (_) => notifier.remove(combo.id),
          child: SwitchListTile(
            value: combo.enabled,
            onChanged: (value) => notifier.toggle(combo.id, enabled: value),
            title: Text(
              combo.label,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(combo.punches.map((p) => VoiceCue.of(p, stance).text).join(' - ')),
          ),
        );
      },
    );
  }
}
