import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/settings.dart';
import '../../core/diagnostics/error_log.dart';
import '../../core/lock/lock_service.dart';
import '../../core/time/hijri.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../doctor_ai/ai_config.dart';
import '../doctor_ai/ai_consent.dart';
import '../doctor_ai/ai_consent_sheet.dart';
import '../doctor_ai/ai_settings_section.dart';
import '../doctor_ai/doctor_ai_text.dart';
import '../more/more_kit.dart';

final _lockAvailableProvider = FutureProvider<bool>(
  (ref) => ref.watch(lockServiceProvider).isAvailable(),
);

/// Opens the system share sheet for a file; overridable in tests.
final fileSharerProvider = Provider<Future<void> Function(String path)>(
  (ref) =>
      (path) => SharePlus.instance.share(
        ShareParams(files: [XFile(path, mimeType: 'text/plain')]),
      ),
);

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
    BuildContext context,
    WidgetRef ref,
    bool want,
  ) async {
    final s = context.l10n;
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
      messenger.showSnackBar(SnackBar(content: Text(s.settingsLockFailed)));
      return;
    }
    final ok = await service.authenticate(s.settingsLockReason);
    if (ok) {
      await notifier.setLockEnabled(true);
    } else {
      messenger.showSnackBar(SnackBar(content: Text(s.settingsLockFailed)));
    }
  }

  Future<void> _setConsent(BuildContext context, WidgetRef ref, bool on) async {
    if (on) {
      final saved = ref.read(aiConfigProvider).endpoint.trim();
      await showAiConsentSheet(
        context,
        ref,
        saved.isEmpty ? defaultAiEndpoint : saved,
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final done = context.l10n.doctorAiConsentWithdrawn;
    await ref.read(aiConsentProvider.notifier).withdraw();
    messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final canLock = ref.watch(_lockAvailableProvider).value ?? false;
    final notifier = ref.read(settingsProvider.notifier);
    final c = MuiedColors.of(context);

    Widget choice<T>(
      IconData icon,
      String label,
      T value,
      T? current,
      VoidCallback onTap, {
      Key? key,
    }) => KitRow(
      key: key,
      icon: icon,
      title: label,
      onTap: onTap,
      selected: value == current,
      trailing: value == current
          ? Icon(Icons.check, color: c.primary, size: 22)
          : const SizedBox(width: 22),
    );

    final lang = settings.locale?.languageCode;
    final mode = settings.themeMode;

    final hijri = hijriOn(
      settings.showHijri,
      Localizations.localeOf(context).languageCode,
    );
    final ai = context.l10n;
    final consentAt = ref.watch(aiConsentProvider);

    Widget section(String title) => Padding(
      padding: const EdgeInsetsDirectional.only(
        start: Space.xs,
        top: Space.s,
        bottom: Space.l,
      ),
      child: Semantics(
        header: true,
        child: Text(title, style: MuiedType.headline.copyWith(color: c.ink)),
      ),
    );

    return KitPage(
      title: context.l10n.moreSettings,
      child: KitList(
        children: [
          section(s.settingsGeneral),
          KitGroup(
            title: s.settingsLanguage,
            children: [
              choice<String?>(
                Icons.translate,
                s.settingsLangSystem,
                null,
                lang,
                () => notifier.setLocale(null),
                key: const Key('lang-system'),
              ),
              choice<String?>(
                Icons.language,
                s.settingsLangAr,
                'ar',
                lang,
                () => notifier.setLocale(const Locale('ar')),
                key: const Key('lang-ar'),
              ),
              choice<String?>(
                Icons.language,
                s.settingsLangEn,
                'en',
                lang,
                () => notifier.setLocale(const Locale('en')),
                key: const Key('lang-en'),
              ),
            ],
          ),
          KitGroup(
            title: s.settingsTheme,
            children: [
              choice<ThemeMode>(
                Icons.brightness_auto_outlined,
                s.settingsThemeSystem,
                ThemeMode.system,
                mode,
                () => notifier.setThemeMode(ThemeMode.system),
                key: const Key('theme-system'),
              ),
              choice<ThemeMode>(
                Icons.light_mode_outlined,
                s.settingsThemeLight,
                ThemeMode.light,
                mode,
                () => notifier.setThemeMode(ThemeMode.light),
                key: const Key('theme-light'),
              ),
              choice<ThemeMode>(
                Icons.dark_mode_outlined,
                s.settingsThemeDark,
                ThemeMode.dark,
                mode,
                () => notifier.setThemeMode(ThemeMode.dark),
                key: const Key('theme-dark'),
              ),
            ],
          ),
          KitGroup(
            title: s.settingsDates,
            children: [
              KitRow(
                icon: Icons.calendar_month_outlined,
                title: s.settingsShowHijri,
                subtitle: s.settingsShowHijriHint,
                onTap: () => notifier.setShowHijri(!hijri),
                trailing: KitSwitch(
                  key: const Key('hijriSwitch'),
                  value: hijri,
                  onChanged: notifier.setShowHijri,
                ),
              ),
            ],
          ),
          section(s.settingsPrivacy),
          KitGroup(
            children: [
              // Kept while the lock is on, so it can be turned off even after
              // the phone's screen lock was removed.
              if (canLock || settings.lockEnabled)
                KitRow(
                  icon: Icons.lock_outline,
                  title: s.settingsAppLock,
                  subtitle: s.settingsAppLockHint,
                  onTap: () => _toggleLock(context, ref, !settings.lockEnabled),
                  trailing: KitSwitch(
                    key: const Key('lockSwitch'),
                    value: settings.lockEnabled,
                    onChanged: (v) => _toggleLock(context, ref, v),
                  ),
                ),
              KitRow(
                icon: Icons.verified_user_outlined,
                title: ai.doctorAiConsentSetting,
                subtitle: consentAt == null
                    ? ai.doctorAiConsentNotGiven
                    : ai.doctorAiConsentGivenOn(consentAt),
                onTap: () => _setConsent(context, ref, consentAt == null),
                trailing: KitSwitch(
                  key: const Key('aiConsentSwitch'),
                  value: consentAt != null,
                  onChanged: (v) => _setConsent(context, ref, v),
                ),
              ),
              KitRow(
                key: const Key('exportErrorLog'),
                icon: Icons.bug_report_outlined,
                title: context.l10n.settingsExportLog,
                subtitle: context.l10n.settingsExportLogHint,
                onTap: () => _exportLog(context, ref),
              ),
            ],
          ),
          section(s.settingsDoctorAi),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Radii.section),
              border: Border.all(color: c.line),
            ),
            child: const Padding(
              padding: EdgeInsetsDirectional.all(Space.l),
              child: AiSettingsSection(showConsent: false),
            ),
          ),
          const SizedBox(height: Space.xxl),
        ],
      ),
    );
  }
}
