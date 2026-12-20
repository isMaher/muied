import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/settings.dart';
import '../../core/diagnostics/error_log.dart';
import '../../core/lock/lock_service.dart';
import '../../core/time/hijri.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../doctor_ai/ai_settings_section.dart';
import '../more/more_kit.dart';
import 'settings_strings.dart';

final _lockAvailableProvider =
    FutureProvider<bool>((ref) => ref.watch(lockServiceProvider).isAvailable());

/// Opens the system share sheet for a file; overridable in tests.
final fileSharerProvider = Provider<Future<void> Function(String path)>(
    (ref) => (path) => SharePlus.instance
        .share(ShareParams(files: [XFile(path, mimeType: 'text/plain')])));

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _exportLog(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final empty = context.l10n.settingsExportLogEmpty;
    final share = ref.read(fileSharerProvider);
    final file = await ref.read(errorLogProvider).readyFile();
    if (file == null) {
      messenger.showSnackBar(SnackBar(content: Text(empty)));
      return;
    }
    await share(file.path);
  }

  Future<void> _toggleLock(
      BuildContext context, WidgetRef ref, bool want) async {
    final s = SettingsStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(settingsProvider.notifier);
    if (!want) {
      await notifier.setLockEnabled(false);
      return;
    }
    final service = ref.read(lockServiceProvider);
    // Only with a screen lock or enrolled biometrics on the phone: without
    // them the lock could never be opened again.
    if (!await service.isAvailable()) {
      messenger.showSnackBar(SnackBar(content: Text(s.lockFailed)));
      return;
    }
    final ok = await service.authenticate(s.lockReason);
    if (ok) {
      await notifier.setLockEnabled(true);
    } else {
      messenger.showSnackBar(SnackBar(content: Text(s.lockFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = SettingsStrings.of(context);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final canLock = ref.watch(_lockAvailableProvider).value ?? false;
    final notifier = ref.read(settingsProvider.notifier);
    final c = MuiedColors.of(context);

    Widget choice<T>(IconData icon, String label, T value, T? current,
            VoidCallback onTap, {Key? key}) =>
        KitRow(
          key: key,
          icon: icon,
          title: label,
          onTap: onTap,
          trailing: value == current
              ? Icon(Icons.check, color: c.primary, size: 22)
              : const SizedBox(width: 22),
        );

    final lang = settings.locale?.languageCode;
    final mode = settings.themeMode;

    return KitPage(
      title: context.l10n.moreSettings,
      child: KitList(
        children: [
          KitGroup(title: s.language, children: [
            choice<String?>(Icons.translate, s.langSystem, null, lang,
                () => notifier.setLocale(null),
                key: const Key('lang-system')),
            choice<String?>(Icons.language, s.langAr, 'ar', lang,
                () => notifier.setLocale(const Locale('ar')),
                key: const Key('lang-ar')),
            choice<String?>(Icons.language, s.langEn, 'en', lang,
                () => notifier.setLocale(const Locale('en')),
                key: const Key('lang-en')),
          ]),
          KitGroup(title: s.theme, children: [
            choice<ThemeMode>(Icons.brightness_auto_outlined, s.themeSystem,
                ThemeMode.system, mode, () => notifier.setThemeMode(ThemeMode.system),
                key: const Key('theme-system')),
            choice<ThemeMode>(Icons.light_mode_outlined, s.themeLight,
                ThemeMode.light, mode, () => notifier.setThemeMode(ThemeMode.light),
                key: const Key('theme-light')),
            choice<ThemeMode>(Icons.dark_mode_outlined, s.themeDark,
                ThemeMode.dark, mode, () => notifier.setThemeMode(ThemeMode.dark),
                key: const Key('theme-dark')),
          ]),
          // Kept while the lock is on, so it can be turned off even after
          // the phone's screen lock was removed.
          if (canLock || settings.lockEnabled)
            KitGroup(title: s.security, children: [
              KitRow(
                icon: Icons.lock_outline,
                title: s.appLock,
                subtitle: s.appLockHint,
                onTap: () => _toggleLock(context, ref, !settings.lockEnabled),
                trailing: KitSwitch(
                  key: const Key('lockSwitch'),
                  value: settings.lockEnabled,
                  onChanged: (v) => _toggleLock(context, ref, v),
                ),
              ),
            ]),
          KitGroup(title: context.l10n.settingsDiagnostics, children: [
            KitRow(
              key: const Key('exportErrorLog'),
              icon: Icons.bug_report_outlined,
              title: context.l10n.settingsExportLog,
              subtitle: context.l10n.settingsExportLogHint,
              onTap: () => _exportLog(context, ref),
            ),
          ]),
          Padding(
            padding: const EdgeInsetsDirectional.only(
                start: Space.xs, bottom: Space.s),
            child: Text(s.doctorAi,
                style: MuiedType.label
                    .copyWith(color: c.inkMuted, fontWeight: FontWeight.w600)),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Radii.section),
              border: Border.all(color: c.line),
            ),
            child: const Padding(
              padding: EdgeInsetsDirectional.all(Space.l),
              child: AiSettingsSection(),
            ),
          ),
          const SizedBox(height: Space.xxl),
          Builder(builder: (context) {
            final hijri = hijriOn(settings.showHijri,
                Localizations.localeOf(context).languageCode);
            return KitGroup(title: s.dates, children: [
              KitRow(
                icon: Icons.calendar_month_outlined,
                title: s.showHijri,
                subtitle: s.showHijriHint,
                onTap: () => notifier.setShowHijri(!hijri),
                trailing: KitSwitch(
                  key: const Key('hijriSwitch'),
                  value: hijri,
                  onChanged: notifier.setShowHijri,
                ),
              ),
            ]);
          }),
        ],
      ),
    );
  }
}
