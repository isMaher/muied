import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/lock/lock_gate.dart';
import '../core/time/now.dart';
import '../features/sos/lock_emergency_panel.dart';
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
    final async = ref.watch(settingsProvider);
    final settings = async.value;
    if (settings == null) {
      // main() loads settings before runApp, so this is only reached when
      // reading them failed (or in tests that skip the preload).
      return MaterialApp(
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        localizationsDelegates: _delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: async.hasError
            ? SettingsErrorScreen(
                onRetry: () => ref.invalidate(settingsProvider),
              )
            : const Scaffold(),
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
          emergencyPanel: (onBack) => LockEmergencyPanel(onBack: onBack),
          child: child ?? const SizedBox(),
        ),
      ),
    );
  }
}

/// Shown when the saved settings cannot be read, instead of a blank screen.
class SettingsErrorScreen extends StatelessWidget {
  const SettingsErrorScreen({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      key: const Key('settings-error'),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 56, color: scheme.error),
                const SizedBox(height: 16),
                Text(
                  ar ? 'تعذّر فتح مُعِدّ' : 'Muied could not start',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  ar
                      ? 'لم نتمكن من قراءة الإعدادات المحفوظة. بياناتك لم تتغير.'
                      : 'Your saved settings could not be read. Your data is unchanged.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('settings-retry'),
                  style: FilledButton.styleFrom(elevation: 0),
                  onPressed: onRetry,
                  child: Text(ar ? 'حاول مجددًا' : 'Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
