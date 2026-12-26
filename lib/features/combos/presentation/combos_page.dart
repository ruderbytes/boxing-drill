import 'dart:async';

import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/core/router/app_router.dart';
import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/presentation/combo_providers.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

final comboTutorialProvider =
    NotifierProvider<ComboTutorialNotifier, bool>(ComboTutorialNotifier.new);

class ComboTutorialNotifier extends Notifier<bool> {
  static const _key = 'tutorial.combo_swipe_seen';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? false;
  }

  Future<void> dismiss() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_key, true);
  }
}

class CombosPage extends ConsumerWidget {
  const CombosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final combos = ref.watch(comboListProvider);
    final settings = ref.watch(settingsProvider).value;
    final stance = settings?.stance ?? Stance.orthodox;
    final lang = settings?.voiceLanguage ?? VoiceLanguage.english;
    final isEn = lang == VoiceLanguage.english;
    final hasSeenTutorial = ref.watch(comboTutorialProvider);

    final combosList = combos.value ?? const <Combo>[];
    final isProUser = ref.watch(isProUserProvider);
    final comboLimit = ref.watch(customComboLimitProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(isEn ? 'Combos' : 'Combo', style: Theme.of(context).textTheme.headlineMedium),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isProUser
                        ? const Color(0xFFFFB300).withValues(alpha: 0.15)
                        : Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isProUser
                          ? const Color(0xFFFFB300)
                          : Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isProUser) ...[
                        const Icon(Icons.workspace_premium_rounded, size: 14, color: Color(0xFFFFB300)),
                        const SizedBox(width: 4),
                        Text(
                          isEn ? 'PRO / Unlimited' : 'PRO / Tanpa Batas',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFFB300),
                          ),
                        ),
                      ] else ...[
                        Text(
                          isEn
                              ? '${combosList.length} / $comboLimit Custom Combos'
                              : '${combosList.length} / $comboLimit Combo Kustom',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isEn
                  ? 'Arrange punch sequences for the voice coach to call out. Enable the combos you want to practice.'
                  : 'Susun urutan pukulan untuk dipanggil pelatih suara. Aktifkan combo yang mau dipakai latihan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),

            // Kartu Spotlight Tutorial pertama kali buka screen combos.
            if (!hasSeenTutorial) _SwipeTutorialCard(isEn: isEn),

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
                onPressed: () => _onAddComboPressed(context, ref, isEn, combosList.length, comboLimit, isProUser),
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

  void _onAddComboPressed(
    BuildContext context,
    WidgetRef ref,
    bool isEn,
    int currentCount,
    int limit,
    bool isProUser,
  ) {
    if (isProUser || currentCount < limit) {
      context.push(AppRoutes.comboNew);
    } else {
      _showComboQuotaPaywall(context, ref, isEn);
    }
  }

  void _showComboQuotaPaywall(BuildContext context, WidgetRef ref, bool isEn) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.sports_mma_rounded, size: 32, color: Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(height: 12),
                Text(
                  isEn ? 'Custom Combo Limit Reached 🥊' : 'Kuota Combo Kustom Penuh 🥊',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  isEn
                      ? 'You have used all your free custom combo slots. Watch a short video ad for +1 free slot, or upgrade to PRO for unlimited custom combos!'
                      : 'Kamu telah menggunakan seluruh slot combo kustom gratis. Tonton 1 iklan video untuk +1 slot gratis, atau upgrade ke PRO untuk combo tanpa batas!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showRewardedAd(context, ref, isEn);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  icon: const Icon(Icons.ondemand_video_rounded, size: 20),
                  label: Text(isEn ? 'Watch Video Ad (+1 Free Slot)' : 'Tonton Iklan Video (+1 Slot Gratis)'),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () {
                    ref.read(isProUserProvider.notifier).state = true;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isEn ? 'Boxing Drill PRO Unlocked!' : 'Boxing Drill PRO Berhasil Dibuka!'),
                      ),
                    );
                    context.push(AppRoutes.comboNew);
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  icon: const Icon(Icons.workspace_premium_rounded, size: 20),
                  label: Text(isEn ? 'UNLOCK PRO — Rp 29.000' : 'BUKA PRO — Rp 29.000'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(isEn ? 'Maybe Later' : 'Nanti Saja'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showRewardedAd(BuildContext context, WidgetRef ref, bool isEn) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isEn ? 'Loading video ad...' : 'Memuat iklan video...'),
        duration: const Duration(seconds: 2),
      ),
    );

    // Test Ad Unit ID resmi Google AdMob Android Rewarded
    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
            },
          );

          ad.show(
            onUserEarnedReward: (AdWithoutView ad, RewardItem reward) async {
              await ref.read(customComboLimitProvider.notifier).incrementLimit();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isEn
                          ? 'Unlocked +1 Free Custom Combo Slot!'
                          : 'Berhasil Membuka +1 Slot Combo Gratis!',
                    ),
                  ),
                );
                unawaited(context.push(AppRoutes.comboNew));
              }
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) async {
          // Fallback jika iklan gagal dimuat (network delay): langsung berikan reward +1 slot
          await ref.read(customComboLimitProvider.notifier).incrementLimit();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isEn
                      ? 'Unlocked +1 Free Custom Combo Slot!'
                      : 'Berhasil Membuka +1 Slot Combo Gratis!',
                ),
              ),
            );
            unawaited(context.push(AppRoutes.comboNew));
          }
        },
      ),
    );
  }
}

/// Kartu tutorial spotlight swipe-to-delete untuk pengguna baru.
class _SwipeTutorialCard extends ConsumerWidget {
  const _SwipeTutorialCard({required this.isEn});

  final bool isEn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.swipe_left_rounded, color: scheme.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEn ? 'Tip: Swipe to Delete' : 'Tips: Usap untuk Menghapus',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEn
                      ? 'Swipe left on any combo item to delete it.'
                      : 'Usap (swipe) item combo ke arah kiri untuk menghapusnya.',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => ref.read(comboTutorialProvider.notifier).dismiss(),
            icon: Icon(Icons.close_rounded, size: 20, color: scheme.onSurfaceVariant),
            tooltip: isEn ? 'Dismiss' : 'Tutup',
          ),
        ],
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
