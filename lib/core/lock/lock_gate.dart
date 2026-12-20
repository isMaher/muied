import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'lock_service.dart';

/// Shows [child] only after the user authenticated. Locks again when the app
/// goes to the background. Does nothing while [enabled] is false.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  bool _unlocked = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) WidgetsBinding.instance.addPostFrameCallback((_) => _auth());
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
    if (state == AppLifecycleState.paused && widget.enabled) {
      setState(() => _unlocked = false);
    } else if (state == AppLifecycleState.resumed &&
        widget.enabled &&
        !_unlocked) {
      _auth();
    }
  }

  Future<void> _auth() async {
    if (_busy || !mounted) return;
    _busy = true;
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final ok = await ref
        .read(lockServiceProvider)
        .authenticate(ar ? 'افتح مُعِدّ' : 'Unlock Muied');
    _busy = false;
    if (mounted && ok) setState(() => _unlocked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || _unlocked) return widget.child;
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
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
                FilledButton(
                  style: FilledButton.styleFrom(elevation: 0),
                  onPressed: _auth,
                  child: Text(ar ? 'فتح' : 'Unlock'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
