import 'package:combo_caller/core/router/app_router.dart';
import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/presentation/combo_providers.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CombosPage extends ConsumerWidget {
  const CombosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final combos = ref.watch(comboListProvider);
    final stance = ref.watch(settingsProvider).value?.stance ?? Stance.orthodox;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Combo', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Susun urutan pukulan untuk dipanggil pelatih suara. '
              'Aktifkan combo yang mau dipakai latihan.',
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
            // Pembuka Combo Builder (full screen).
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.push(AppRoutes.comboNew),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                icon: const Icon(Icons.add),
                label: const Text('TAMBAH COMBO'),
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
    if (combos.isEmpty) {
      return Center(
        child: Text('Belum ada combo.', style: Theme.of(context).textTheme.bodyMedium),
      );
    }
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
              combo.displayName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(combo.punches.map((p) => VoiceCue.of(p, stance).text).join(' - ')),
          ),
        );
      },
    );
  }
}
