import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The wall clock. Override in tests with a fixed or fake time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// "Now" for the UI. [NowTicker] refreshes it every minute (which includes
/// midnight) and when the app comes back to the foreground.
final nowProvider = NotifierProvider<NowNotifier, DateTime>(NowNotifier.new);

class NowNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => ref.watch(clockProvider)();

  /// Reads the clock again.
  void refresh() => state = ref.read(clockProvider)();
}

/// Today at 00:00. Changes only when the day changes, so providers that key
/// a database query on the day are not rebuilt every minute.
final todayProvider = Provider<DateTime>(
  (ref) =>
      ref.watch(nowProvider.select((n) => DateTime(n.year, n.month, n.day))),
);

/// Time until the next whole minute after [now].
Duration untilNextMinute(DateTime now) {
  final next = DateTime(now.year, now.month, now.day, now.hour, now.minute + 1);
  return next.difference(now);
}

/// Keeps [nowProvider] fresh: ticks on each minute boundary and refreshes
/// when the app resumes. Mount once near the app root.
class NowTicker extends ConsumerStatefulWidget {
  const NowTicker({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<NowTicker> createState() => _NowTickerState();
}

class _NowTickerState extends ConsumerState<NowTicker>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final now = ref.read(clockProvider)();
    _timer = Timer(untilNextMinute(now), _tick);
  }

  void _tick() {
    if (!mounted) return;
    ref.read(nowProvider.notifier).refresh();
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
