import 'package:combo_caller/core/router/app_router.dart';
import 'package:combo_caller/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

final _router = buildRouter();

class ComboCallerApp extends StatelessWidget {
  const ComboCallerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Combo Caller',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        routerConfig: _router,
      );
}
