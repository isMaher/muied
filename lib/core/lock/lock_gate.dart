import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/sos/emergency_numbers.dart';
import '../../features/sos/sos_page.dart' show uriLauncherProvider;
import '../../l10n/l10n.dart';
import 'lock_service.dart';

/// Shows [child] only after the user authenticated. Does nothing while
/// [enabled] is false.
///
/// [child] stays mounted while locked (it is only kept offstage), so a
/// half-filled form survives a lock. The app locks again only when it was in
/// the background for longer than [grace]: a quick trip to the camera or the
/// file picker does not lock it. While the lock is on, a blank cover hides
/// the content whenever the app is not in the foreground, so the app switcher
/// thumbnail shows no health data.
///
/// When unlocking fails because the phone no longer has a screen lock or
/// biometrics (for example the passcode was removed), the lock screen offers
/// [onTurnOff] instead of locking the user out for good.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({
    super.key,
    required this.enabled,
    required this.child,
    this.grace = const Duration(seconds: 30),
    this.clock = DateTime.now,
    this.onTurnOff,
  });

  final bool enabled;
  final Widget child;
  final Duration grace;
  final DateTime Function() clock;

  /// Turns the app lock off; offered when authentication is unavailable.
  final Future<void> Function()? onTurnOff;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  bool _unlocked = false;
  bool _busy = false;
  bool _covered = false;
  bool _emergency = false;
  bool _unavailable = false;
  DateTime? _backgroundedAt;

  bool get _locked => widget.enabled && !_unlocked;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _auth());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(LockGate old) {
    super.didUpdateWidget(old);
    if (widget.enabled && !old.enabled) {
      // Turning the lock on inside the app: the user is already in.
      _unlocked = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enabled) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        if (!_covered) setState(() => _covered = true);
        // The system auth prompt itself can pause the app; ignore that.
        if (state != AppLifecycleState.inactive && !_busy && _unlocked) {
          _backgroundedAt ??= widget.clock();
        }
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        final expired =
            since != null && widget.clock().difference(since) >= widget.grace;
        setState(() {
          _covered = false;
          if (expired) {
            _unlocked = false;
            _emergency = false;
          }
        });
        if (!_unlocked) _auth();
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _auth() async {
    if (_busy || !mounted) return;
    _busy = true;
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final service = ref.read(lockServiceProvider);
    final ok = await service.authenticate(ar ? 'افتح مُعِدّ' : 'Unlock Muied');
    // A failure with no screen lock or biometrics left on the phone would
    // repeat forever; notice it so the lock screen can offer a way out.
    final unavailable = !ok && !await service.isAvailable();
    _busy = false;
    if (!mounted) return;
    setState(() {
      _unavailable = unavailable;
      if (ok) {
        _unlocked = true;
        _emergency = false;
      }
    });
  }

  Future<void> _turnOff() async {
    await widget.onTurnOff?.call();
    if (mounted) setState(() => _unavailable = false);
  }

  Future<void> _call(String number) =>
      ref.read(uriLauncherProvider)(Uri(scheme: 'tel', path: number));

  @override
  Widget build(BuildContext context) {
    final locked = _locked;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Kept mounted in every state so navigation and form state survive.
        Offstage(
          offstage: locked,
          child: TickerMode(enabled: !locked, child: widget.child),
        ),
        if (locked)
          _emergency
              ? _EmergencyPanel(
                  onCall: _call,
                  onBack: () => setState(() => _emergency = false))
              : _LockScreen(
                  onUnlock: _auth,
                  onEmergency: () => setState(() => _emergency = true),
                  onTurnOff: _unavailable && widget.onTurnOff != null
                      ? _turnOff
                      : null),
        if (widget.enabled && _covered && !locked) const _PrivacyCover(),
      ],
    );
  }
}

class _LockScreen extends StatefulWidget {
  const _LockScreen({
    required this.onUnlock,
    required this.onEmergency,
    this.onTurnOff,
  });
  final VoidCallback onUnlock, onEmergency;

  /// Shown only when the phone can no longer authenticate.
  final VoidCallback? onTurnOff;

  @override
  State<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<_LockScreen> {
  /// Second step before turning the lock off: the gate sits above the app's
  /// Navigator, so a dialog cannot be used here.
  bool _confirm = false;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final scheme = Theme.of(context).colorScheme;
    final turnOff = widget.onTurnOff;
    final List<Widget> actions;
    if (turnOff == null) {
      actions = [
        FilledButton(
          style: FilledButton.styleFrom(elevation: 0),
          onPressed: widget.onUnlock,
          child: Text(ar ? 'فتح' : 'Unlock'),
        ),
      ];
    } else if (!_confirm) {
      actions = [
        Text(
          ar
              ? 'لا يوجد قفل شاشة أو بصمة في هاتفك الآن، فلا يمكن فتح مُعِدّ.'
              : 'Your phone has no screen lock or biometrics now, so Muied cannot be unlocked.',
          key: const Key('lock-unavailable'),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('lock-turn-off'),
          style: FilledButton.styleFrom(elevation: 0),
          onPressed: () => setState(() => _confirm = true),
          child: Text(ar ? 'إيقاف قفل التطبيق' : 'Turn off app lock'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: widget.onUnlock,
          child: Text(ar ? 'حاول مجددًا' : 'Try again'),
        ),
      ];
    } else {
      actions = [
        Text(
          ar
              ? 'سيفتح مُعِدّ دون تحقق. يمكنك تفعيل القفل من الإعدادات بعد ضبط قفل الشاشة في هاتفك.'
              : 'Muied will open without a check. You can turn the lock on again in Settings after you set a screen lock on your phone.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('lock-turn-off-confirm'),
          style: FilledButton.styleFrom(elevation: 0),
          onPressed: turnOff,
          child: Text(ar ? 'إيقاف القفل' : 'Turn off'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => setState(() => _confirm = false),
          child: Text(ar ? 'إلغاء' : 'Cancel'),
        ),
      ];
    }
    return Scaffold(
      key: const Key('lock-screen'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 56, color: scheme.primary),
                const SizedBox(height: 16),
                Text(ar ? 'مُعِدّ مقفل' : 'Muied is locked',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600)),
                const SizedBox(height: 24),
                ...actions,
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('lock-emergency'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(color: scheme.error),
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: widget.onEmergency,
                  icon: const Icon(Icons.emergency_outlined),
                  label: Text(ar ? 'طوارئ' : 'Emergency'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Emergency numbers only: no profile or medicine data while locked.
class _EmergencyPanel extends ConsumerWidget {
  const _EmergencyPanel({required this.onCall, required this.onBack});
  final void Function(String) onCall;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      key: const Key('lock-emergency-panel'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(24),
          children: [
            Text(s.sosTapToCall,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            for (final n in ref.watch(emergencyNumbersProvider).numbers)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 12),
                child: FilledButton.icon(
                  key: ValueKey('lock-sos-${n.number}'),
                  style: FilledButton.styleFrom(
                    elevation: 0,
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                    minimumSize: const Size.fromHeight(56),
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  onPressed: () => onCall(n.number),
                  icon: const Icon(Icons.call),
                  label: Text('${n.number}  ·  ${n.label(ar: ar)}'),
                ),
              ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('lock-emergency-back'),
              onPressed: onBack,
              child: Text(s.sosBack),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opaque cover shown while the app is not in the foreground.
class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      key: const Key('privacy-cover'),
      color: scheme.surface,
      child: Center(
        child: Icon(Icons.lock_outline, size: 56, color: scheme.primary),
      ),
    );
  }
}
