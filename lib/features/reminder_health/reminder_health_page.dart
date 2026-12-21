import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../more/more_kit.dart';
import 'reminder_health_platform.dart';

/// Reminder check (M-27): shows the phone settings that stop reminders,
/// the next scheduled reminder, and sends a test reminder.
class ReminderHealthPage extends ConsumerStatefulWidget {
  const ReminderHealthPage({super.key});

  @override
  ConsumerState<ReminderHealthPage> createState() => _ReminderHealthPageState();
}

class _ReminderHealthPageState extends ConsumerState<ReminderHealthPage>
    with WidgetsBindingObserver {
  ReminderHealthSnapshot? _snap;
  bool _sending = false;

  ReminderHealthPlatform get _platform =>
      ref.read(reminderHealthPlatformProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The user comes back from a system screen: read the settings again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await _platform.check();
    if (mounted) setState(() => _snap = s);
  }

  Future<void> _open(SettingTarget t) async {
    await _platform.open(t);
  }

  Future<void> _sendTest() async {
    final s = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    var ok = true;
    try {
      await _platform.sendTest(
        channelName: s.remindersChannelDoses,
        title: s.reminderHealthTestTitle,
        body: s.reminderHealthTestBody,
      );
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _sending = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? s.reminderHealthTestSent : s.reminderHealthTestFailed,
        ),
      ),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final snap = _snap;
    return KitPage(
      title: s.reminderHealthTitle,
      bottomBar: KitBottomBar(
        children: [
          KitPrimaryButton(
            key: const Key('sendTestReminder'),
            label: s.reminderHealthSendTest,
            icon: Icons.notifications_active_outlined,
            onPressed: _sending ? null : _sendTest,
          ),
        ],
      ),
      child: snap == null
          ? const Center(child: CircularProgressIndicator())
          : KitList(
              children: [
                _IntroText(
                  s.reminderHealthIntro,
                  style: MuiedType.body.copyWith(color: c.inkMuted),
                  mark: c.danger,
                ),
                const SizedBox(height: Space.l),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    snap.problems == 0
                        ? s.reminderHealthAllGood
                        : s.reminderHealthProblems(snap.problems),
                    style: MuiedType.headline.copyWith(
                      color: snap.problems == 0 ? c.primary : c.danger,
                    ),
                  ),
                ),
                const SizedBox(height: Space.l),
                KitGroup(
                  children: [
                    if (snap.notifications != null)
                      _CheckRow(
                        key: const Key('check-notifications'),
                        icon: Icons.notifications_outlined,
                        title: s.reminderHealthNotifications,
                        ok: snap.notifications!,
                        okText: s.reminderHealthAllowed,
                        badText: s.reminderHealthNotificationsBad,
                        onFix: () => _open(SettingTarget.notifications),
                      ),
                    if (snap.exactAlarms != null)
                      _CheckRow(
                        key: const Key('check-exactAlarms'),
                        icon: Icons.alarm,
                        title: s.reminderHealthExactAlarms,
                        ok: snap.exactAlarms!,
                        okText: s.reminderHealthAllowed,
                        badText: s.reminderHealthExactAlarmsBad,
                        onFix: () => _open(SettingTarget.exactAlarms),
                      ),
                    if (snap.battery != null)
                      _CheckRow(
                        key: const Key('check-battery'),
                        icon: Icons.battery_alert_outlined,
                        title: s.reminderHealthBattery,
                        ok: snap.battery!,
                        okText: s.reminderHealthBatteryOk,
                        badText: s.reminderHealthBatteryBad,
                        onFix: () => _open(SettingTarget.battery),
                      ),
                    KitRow(
                      key: const Key('check-next'),
                      icon: Icons.schedule,
                      title: s.reminderHealthNext,
                      subtitle: snap.nextAlarm != null
                          ? _nextAt(context, snap.nextAlarm!, DateTime.now())
                          : snap.pendingCount > 0
                          ? s.reminderHealthScheduledCount(snap.pendingCount)
                          : s.reminderHealthNoneScheduled,
                    ),
                  ],
                ),
                KitGroup(
                  children: [
                    KitRow(
                      key: const Key('openHelp'),
                      icon: Icons.help_outline,
                      title: s.helpMoreRow,
                      subtitle: s.helpMoreRowHint,
                      trailing: const KitChevron(),
                      onTap: () => context.push('/more/help'),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    super.key,
    required this.icon,
    required this.title,
    required this.ok,
    required this.okText,
    required this.badText,
    required this.onFix,
  });

  final IconData icon;
  final String title;
  final bool ok;
  final String okText;
  final String badText;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final s = context.l10n;
    return KitRow(
      icon: icon,
      title: title,
      subtitle: ok ? okText : badText,
      danger: !ok,
      onTap: ok ? null : onFix,
      trailing: Semantics(
        label: ok ? s.reminderHealthOk : s.reminderHealthNeedsFix,
        child: ExcludeSemantics(
          // An icon: the app font has no ✓ or ✗ glyph.
          child: Icon(
            ok ? Icons.check_rounded : Icons.close_rounded,
            size: 26,
            color: ok ? c.primary : c.danger,
          ),
        ),
      ),
    );
  }
}

/// The intro with its ✗ drawn as the same icon the rows use: the app font
/// has no ✗ glyph. Screen readers still read the text as written.
class _IntroText extends StatelessWidget {
  const _IntroText(this.text, {required this.style, required this.mark});
  final String text;
  final TextStyle style;
  final Color mark;

  @override
  Widget build(BuildContext context) {
    final parts = text.split('✗');
    // Text scales widget spans itself, so the icon is sized unscaled.
    final size = style.fontSize ?? 16;
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            children: [
              for (var i = 0; i < parts.length; i++) ...[
                if (i > 0)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(Icons.close_rounded, size: size, color: mark),
                  ),
                TextSpan(text: parts[i]),
              ],
            ],
          ),
          style: style,
        ),
      ),
    );
  }
}

/// "Today, 8:00 PM", "Tomorrow, …" or the short date and time.
String _nextAt(BuildContext context, DateTime at, DateTime now) {
  final s = context.l10n;
  final locale = Localizations.localeOf(context).languageCode;
  final time = DateFormat.jm(locale).format(at);
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(at.year, at.month, at.day);
  return switch (day.difference(today).inDays) {
    0 => s.reminderHealthToday(time),
    1 => s.reminderHealthTomorrow(time),
    _ => s.reminderHealthDateTime(DateFormat.MMMEd(locale).format(at), time),
  };
}
