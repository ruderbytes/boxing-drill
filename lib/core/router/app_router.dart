import 'dart:async';

import 'package:combo_caller/features/combos/presentation/combo_builder_page.dart';
import 'package:combo_caller/features/combos/presentation/combos_page.dart';
import 'package:combo_caller/features/drill/presentation/drill_controller.dart';
import 'package:combo_caller/features/drill/presentation/drill_page.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_page.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:combo_caller/features/stats/presentation/stats_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

abstract final class AppRoutes {
  static const drill = '/';
  static const combos = '/combos';
  static const stats = '/stats';
  static const comboNew = '/combos/new';
  static const settings = '/settings';
}

GoRouter buildRouter() => GoRouter(
      routes: [
        // Full screen di luar shell: builder combo tanpa bottom nav.
        GoRoute(path: AppRoutes.comboNew, builder: (_, __) => const ComboBuilderPage()),
        ShellRoute(
          builder: (context, state, child) => _HomeShell(path: state.uri.path, child: child),
          routes: [
            GoRoute(path: AppRoutes.drill, builder: (_, __) => const DrillPage()),
            GoRoute(path: AppRoutes.combos, builder: (_, __) => const CombosPage()),
            GoRoute(path: AppRoutes.stats, builder: (_, __) => const StatsPage()),
            GoRoute(path: AppRoutes.settings, builder: (_, __) => const SettingsPage()),
          ],
        ),
      ],
    );

class _HomeShell extends ConsumerWidget {
  const _HomeShell({required this.path, required this.child});

  static const _paths = [AppRoutes.drill, AppRoutes.combos, AppRoutes.stats, AppRoutes.settings];

  final String path;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = _paths.indexOf(path).clamp(0, _paths.length - 1);
    final lang = ref.watch(settingsProvider).value?.voiceLanguage ?? VoiceLanguage.english;
    final isEn = lang == VoiceLanguage.english;
    final drill = ref.watch(drillControllerProvider);
    final isDrillActive = drill.isActive;

    return Scaffold(
      body: child,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AdaptiveBannerAdWidget(),
          if (!isDrillActive)
            NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => context.go(_paths[i]),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.sports_mma), label: isEn ? 'Drill' : 'Latihan'),
                NavigationDestination(icon: const Icon(Icons.list_alt), label: isEn ? 'Combos' : 'Combo'),
                NavigationDestination(icon: const Icon(Icons.bar_chart), label: isEn ? 'Stats' : 'Statistik'),
                NavigationDestination(icon: const Icon(Icons.tune), label: isEn ? 'Settings' : 'Pengaturan'),
              ],
            ),
        ],
      ),
    );
  }
}

/// Banner Iklan Anchored Adaptive AdMob untuk Memaksimalkan Pendapatan (High Fill Rate & eCPM).
class AdaptiveBannerAdWidget extends StatefulWidget {
  const AdaptiveBannerAdWidget({super.key});

  @override
  State<AdaptiveBannerAdWidget> createState() => _AdaptiveBannerAdWidgetState();
}

class _AdaptiveBannerAdWidgetState extends State<AdaptiveBannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  // Test Ad Unit ID resmi Google AdMob Android Banner
  static const _adUnitId = 'ca-app-pub-3940256099942544/6300978111';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadAd();
  }

  void _loadAd() {
    final width = MediaQuery.of(context).size.width.truncate();
    if (width <= 0) return;

    AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width).then((size) {
      if (size == null || !mounted) return;

      _bannerAd?.dispose();
      _bannerAd = BannerAd(
        adUnitId: _adUnitId,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted) {
              setState(() {
                _isLoaded = true;
              });
            }
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            if (mounted) {
              setState(() {
                _isLoaded = false;
                _bannerAd = null;
              });
            }
          },
        ),
      );
      unawaited(_bannerAd!.load());
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      alignment: Alignment.center,
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
