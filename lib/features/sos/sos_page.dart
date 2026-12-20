import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../home/home_data.dart';
import 'sos_strings.dart';

/// Opens a URI; overridable in tests.
final uriLauncherProvider = Provider<Future<bool> Function(Uri)>(
    (ref) => (uri) => launchUrl(uri));

final _sosMedicinesProvider = StreamProvider<List<Medicine>>((ref) => ref
    .watch(medicinesRepositoryProvider)
    .watchActive(ref.watch(homeClockProvider)()));

class SosPage extends ConsumerWidget {
  const SosPage({super.key});

  Future<void> _call(
      BuildContext context, WidgetRef ref, String number) async {
    final ok =
        await ref.read(uriLauncherProvider)(Uri(scheme: 'tel', path: number));
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(SosStrings.of(context).callFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = SosStrings.of(context);
    final profile = ref.watch(homeProfileProvider).value;
    final meds = ref.watch(_sosMedicinesProvider).value ?? const [];
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    String orNone(String? v) => (v == null || v.trim().isEmpty) ? s.none : v;
    final blood = profile == null || profile.bloodType.name == 'unknown'
        ? s.none
        : profile.bloodType.label;
    final phone = profile?.emergencyContactPhone.trim() ?? '';
    final contactName = profile?.emergencyContactName.trim() ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(s.title)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          Text(s.tapToCall, style: t.bodyMedium),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              for (final (number, label) in s.numbers)
                Material(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    key: ValueKey('sos-$number'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _call(context, ref, number),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(number,
                              style: TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onErrorContainer)),
                          const SizedBox(height: 4),
                          Text(label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: t.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onErrorContainer)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text(s.emergencyCard,
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (profile != null && profile.name.trim().isNotEmpty)
                    Text(profile.name,
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  _Row(s.bloodType, blood),
                  _Row(s.allergies, orNone(profile?.allergies)),
                  _Row(s.conditions, orNone(profile?.chronicConditions)),
                  _Row(
                      s.medicines,
                      meds.isEmpty
                          ? s.none
                          : meds
                              .map((m) => m.dose.isEmpty
                                  ? m.name
                                  : '${m.name} ${m.dose}')
                              .join('، ')),
                  _Row(
                      s.contact,
                      contactName.isEmpty && phone.isEmpty
                          ? s.none
                          : [contactName, phone]
                              .where((e) => e.isNotEmpty)
                              .join(' · ')),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _call(context, ref, phone),
                      icon: const Icon(Icons.call_outlined),
                      label: Text(s.callContact),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.labelMedium),
          Text(value, style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
