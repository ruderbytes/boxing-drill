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
                Text(
                  tr(lang, en: 'Combos', id: 'Combo', es: 'Combos', ja: 'コンボ', fr: 'Combos'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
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
                          tr(lang, en: 'PRO / Unlimited', id: 'PRO / Tanpa Batas', es: 'PRO / Ilimitado', ja: 'PRO / 無制限', fr: 'PRO / Illimité'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFFB300),
                          ),
                        ),
                      ] else ...[
                        Text(
                          tr(
                            lang,
                            en: '${combosList.length} / $comboLimit Custom Combos',
                            id: '${combosList.length} / $comboLimit Combo Kustom',
                            es: '${combosList.length} / $comboLimit Combos Personalizados',
                            ja: '${combosList.length} / $comboLimit カスタムコンボ',
                            fr: '${combosList.length} / $comboLimit Combos Personnalisés',
                          ),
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
              tr(
                lang,
                en: 'Arrange punch sequences for the voice coach to call out. Enable the combos you want to practice.',
                id: 'Susun urutan pukulan untuk dipanggil pelatih suara. Aktifkan combo yang mau dipakai latihan.',
                es: 'Organiza secuencias de golpes para que el entrenador las pida. Activa los combos que quieras practicar.',
                ja: 'ボイスコーチが呼ぶパンチシーケンスを配置します。練習したいコンボを有効にしてください。',
                fr: 'Organisez des séquences de coups pour le coach vocal. Activez les combos que vous souhaitez pratiquer.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),

            // Kartu Spotlight Tutorial pertama kali buka screen combos.
            if (!hasSeenTutorial) _SwipeTutorialCard(lang: lang),

            Expanded(
              child: combos.when(
                data: (list) => _ComboList(combos: list, stance: stance, language: lang),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                  child: Text(
                    tr(
                      lang,
                      en: 'Failed to load combos: $error',
                      id: 'Gagal memuat combo: $error',
                      es: 'Error al cargar combos: $error',
                      ja: 'コンボの読み込みに失敗しました: $error',
                      fr: 'Échec du chargement des combos: $error',
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Pembuka Combo Builder (full screen).
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _onAddComboPressed(context, ref, lang, combosList.length, comboLimit, isProUser),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                ),
                icon: const Icon(Icons.add, size: 22),
                label: Text(tr(lang, en: 'ADD COMBO', id: 'TAMBAH COMBO', es: 'AÑADIR COMBO', ja: 'コンボを追加', fr: 'AJOUTER UN COMBO')),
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
    VoiceLanguage lang,
    int currentCount,
    int limit,
    bool isProUser,
  ) {
    if (isProUser || currentCount < limit) {
      context.push(AppRoutes.comboNew);
    } else {
      _showComboQuotaPaywall(context, ref, lang);
    }
  }

  void _showComboQuotaPaywall(BuildContext context, WidgetRef ref, VoiceLanguage lang) {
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
                  tr(
                    lang,
                    en: 'Custom Combo Limit Reached 🥊',
                    id: 'Kuota Combo Kustom Penuh 🥊',
                    es: 'Límite de Combos Alcanzado 🥊',
                    ja: 'カスタムコンボの上限に達しました 🥊',
                    fr: 'Limite de Combos Personnalisés Atteinte 🥊',
                  ),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    lang,
                    en: 'You have used all your free custom combo slots. Watch a short video ad for +1 free slot, or upgrade to PRO for unlimited custom combos!',
                    id: 'Kamu telah menggunakan seluruh slot combo kustom gratis. Tonton 1 iklan video untuk +1 slot gratis, atau upgrade ke PRO untuk combo tanpa batas!',
                    es: 'Has usado todos tus slots de combos gratuitos. Mira un video corto para +1 slot gratis, ¡o mejora a PRO para combos ilimitados!',
                    ja: '無料のカスタムコンボ枠をすべて使用しました。短い動画広告を見て+1枠獲得するか、PROにアップグレードして無制限に使用できます！',
                    fr: 'Vous avez utilisé tous vos emplacements de combos gratuits. Regardez une courte vidéo pour +1 emplacement gratuit, ou passez à PRO pour des combos illimités !',
                  ),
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
                    _showRewardedAd(context, ref, lang);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  icon: const Icon(Icons.ondemand_video_rounded, size: 20),
                  label: Text(
                    tr(
                      lang,
                      en: 'Watch Video Ad (+1 Free Slot)',
                      id: 'Tonton Iklan Video (+1 Slot Gratis)',
                      es: 'Ver Anuncio (+1 Slot Gratis)',
                      ja: '動画広告を見る (+1枠追加)',
                      fr: 'Regarder la Vidéo (+1 Emplacement)',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () {
                    ref.read(isProUserProvider.notifier).state = true;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr(
                            lang,
                            en: 'Boxing Drill PRO Unlocked!',
                            id: 'Boxing Drill PRO Berhasil Dibuka!',
                            es: '¡Boxing Drill PRO Desbloqueado!',
                            ja: 'Boxing Drill PRO が解除されました！',
                            fr: 'Boxing Drill PRO Débloqué !',
                          ),
                        ),
                      ),
                    );
                    context.push(AppRoutes.comboNew);
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  icon: const Icon(Icons.workspace_premium_rounded, size: 20),
                  label: Text(
                    tr(
                      lang,
                      en: 'UNLOCK PRO — Rp 29.000',
                      id: 'BUKA PRO — Rp 29.000',
                      es: 'DESBLOQUEAR PRO — Rp 29.000',
                      ja: 'PROを解除 — Rp 29.000',
                      fr: 'DÉBLOQUER PRO — Rp 29.000',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    tr(
                      lang,
                      en: 'Maybe Later',
                      id: 'Nanti Saja',
                      es: 'Más Tarde',
                      ja: '後で',
                      fr: 'Plus Tard',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showRewardedAd(BuildContext context, WidgetRef ref, VoiceLanguage lang) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(
            lang,
            en: 'Loading video ad...',
            id: 'Memuat iklan video...',
            es: 'Cargando video...',
            ja: '動画広告を読み込み中...',
            fr: 'Chargement de la vidéo...',
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, error) => ad.dispose(),
          );

          ad.show(
            onUserEarnedReward: (AdWithoutView ad, RewardItem reward) async {
              await ref.read(customComboLimitProvider.notifier).incrementLimit();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      tr(
                        lang,
                        en: 'Unlocked +1 Free Custom Combo Slot!',
                        id: 'Berhasil Membuka +1 Slot Combo Gratis!',
                        es: '¡+1 Slot Gratis Desbloqueado!',
                        ja: '無料コンボ枠が+1追加されました！',
                        fr: '+1 Emplacement Gratuit Débloqué !',
                      ),
                    ),
                  ),
                );
                unawaited(context.push(AppRoutes.comboNew));
              }
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) async {
          await ref.read(customComboLimitProvider.notifier).incrementLimit();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  tr(
                    lang,
                    en: 'Unlocked +1 Free Custom Combo Slot!',
                    id: 'Berhasil Membuka +1 Slot Combo Gratis!',
                    es: '¡+1 Slot Gratis Desbloqueado!',
                    ja: '無料コンボ枠が+1追加されました！',
                    fr: '+1 Emplacement Gratuit Débloqué !',
                  ),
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
  const _SwipeTutorialCard({required this.lang});

  final VoiceLanguage lang;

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
                  tr(
                    lang,
                    en: 'Tip: Swipe to Delete',
                    id: 'Tips: Usap untuk Menghapus',
                    es: 'Consejo: Desliza para eliminar',
                    ja: 'ヒント: スワイプして削除',
                    fr: 'Conseil : Glissez pour supprimer',
                  ),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr(
                    lang,
                    en: 'Swipe left on any combo item to delete it.',
                    id: 'Usap (swipe) item combo ke arah kiri untuk menghapusnya.',
                    es: 'Desliza a la izquierda en cualquier combo para eliminarlo.',
                    ja: '削除するにはコンボを左にスワイプします。',
                    fr: 'Glissez vers la gauche sur un combo pour le supprimer.',
                  ),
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
            tooltip: tr(lang, en: 'Dismiss', id: 'Tutup', es: 'Cerrar', ja: '閉じる', fr: 'Fermer'),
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
    if (combos.isEmpty) {
      return Center(
        child: Text(
          tr(
            language,
            en: 'No combos yet.',
            id: 'Belum ada combo.',
            es: 'Aún no hay combos.',
            ja: 'コンボがまだありません。',
            fr: 'Aucun combo pour le moment.',
          ),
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
