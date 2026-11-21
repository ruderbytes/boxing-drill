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
    final settings = ref.watch(settingsProvider).value;
    final stance = settings?.stance ?? Stance.orthodox;
    final lang = settings?.voiceLanguage ?? VoiceLanguage.english;
    final isEn = lang == VoiceLanguage.english;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEn ? 'Combos' : 'Combo', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              isEn
                  ? 'Arrange punch sequences for the voice coach to call out. Enable the combos you want to practice.'
                  : 'Susun urutan pukulan untuk dipanggil pelatih suara. Aktifkan combo yang mau dipakai latihan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: combos.when(
                data: (list) => _ComboList(combos: list, stance: stance, language: lang),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                  child: Text(
                    isEn ? 'Failed to load combos: $error' : 'Gagal memuat combo: $error',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Pembuka Combo Builder (full screen).
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.push(AppRoutes.comboNew),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                ),
                icon: const Icon(Icons.add, size: 22),
                label: Text(isEn ? 'ADD COMBO' : 'TAMBAH COMBO'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComboList extends ConsumerWidget {
  const _ComboList({
    required this.combos,
    required this.stance,
    required this.language,
  });

  final List<Combo> combos;
  final Stance stance;
  final VoiceLanguage language;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(comboListProvider.notifier);
    final isEn = language == VoiceLanguage.english;
    if (combos.isEmpty) {
      return Center(
        child: Text(
          isEn ? 'No combos yet.' : 'Belum ada combo.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: combos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final combo = combos[index];
        return Dismissible(
          key: ValueKey(combo.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.delete),
          ),
          onDismissed: (_) => notifier.remove(combo.id),
          // Kartu seperti di Statistik: permukaan membulat, bukan list garis.
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
            ),
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              value: combo.enabled,
              onChanged: (value) => notifier.toggle(combo.id, enabled: value),
              title: Text(
                combo.displayName,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                combo.punches.map((p) => VoiceCue.of(p, stance).textFor(language)).join(' - '),
              ),
            ),
          ),
        );
      },
    );
  }
}
