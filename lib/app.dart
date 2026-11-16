import 'package:combo_caller/core/router/app_router.dart';
import 'package:combo_caller/core/theme/app_theme.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:combo_caller/features/stats/presentation/stats_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _router = buildRouter();

class ComboCallerApp extends ConsumerWidget {
  const ComboCallerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Aktifkan perekam statistik selama app berjalan.
    ref.watch(statsRecorderProvider);
    return MaterialApp.router(
      title: 'Boxing Drill',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: _router,
      builder: (context, child) => DecoratedBox(
        // Gradasi background tipis & soft di seluruh halaman.
        decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(
          Theme.of(context).brightness,
        )),
        child: child,
      ),
    );
  }
}
