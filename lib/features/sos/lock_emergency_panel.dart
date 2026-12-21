import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/uri_launcher.dart';
import 'emergency_numbers.dart';
import 'sos_strings.dart';

/// Shown from the app lock screen: emergency numbers only, no profile or
/// medicine data while locked.
class LockEmergencyPanel extends ConsumerWidget {
  const LockEmergencyPanel({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = SosStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      key: const Key('lock-emergency-panel'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(24),
          children: [
            Text(s.tapToCall,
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
                  onPressed: () => ref.read(uriLauncherProvider)(
                      Uri(scheme: 'tel', path: n.number)),
                  icon: const Icon(Icons.call),
                  label: Text('${n.number}  ·  ${n.label(ar: s.ar)}'),
                ),
              ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('lock-emergency-back'),
              onPressed: onBack,
              child: Text(s.ar ? 'رجوع' : 'Back'),
            ),
          ],
        ),
      ),
    );
  }
}
