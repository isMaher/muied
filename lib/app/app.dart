import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/lock/lock_gate.dart';
import '../core/time/now.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'settings.dart';
import 'theme.dart';

class MouidApp extends ConsumerWidget {
  const MouidApp({super.key});

  static const _delegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    if (settings == null) {
      // Settings are still loading from disk; show a blank surface.
      return MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(),
      );
    }
    return NowTicker(
      child: MaterialApp.router(
        onGenerateTitle: (c) => AppLocalizations.of(c).appName,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: settings.themeMode,
        locale: settings.locale,
        localizationsDelegates: _delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: ref.watch(routerProvider),
        builder: (context, child) => LockGate(
          enabled: settings.lockEnabled,
          onTurnOff: () =>
              ref.read(settingsProvider.notifier).setLockEnabled(false),
          child: child ?? const SizedBox(),
        ),
      ),
    );
  }
}
