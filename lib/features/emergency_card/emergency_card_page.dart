import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/db/database.dart';
import '../../core/time/now.dart';
import '../../ui/tokens.dart';
import '../home/home_data.dart';
import '../more/more_kit.dart';
import '../more/more_strings.dart' show splitItems;
import '../sos/emergency_numbers.dart';
import 'emergency_card_strings.dart';
import 'emergency_card_view.dart';
import '../reminders/data/medicines_repository.dart';

/// Shares a PNG with a short instruction; overridable in tests.
final cardImageSharerProvider =
    Provider<Future<void> Function(Uint8List png, String text)>(
        (ref) => (png, text) => SharePlus.instance.share(ShareParams(
              text: text,
              files: [
                XFile.fromData(png,
                    mimeType: 'image/png', name: 'emergency-card.png')
              ],
              fileNameOverrides: const ['emergency-card.png'],
            )));

final _cardMedicinesProvider = StreamProvider<List<Medicine>>((ref) => ref
    .watch(medicinesRepositoryProvider)
    .watchActive(ref.watch(todayProvider)));

/// Card data from the profile, active medicines and the emergency numbers.
final emergencyCardDataProvider = Provider<EmergencyCardData>((ref) {
  final p = ref.watch(homeProfileProvider).value;
  final meds = ref.watch(_cardMedicinesProvider).value ?? const [];
  return EmergencyCardData(
    name: p?.name.trim() ?? '',
    bloodType: p == null || p.bloodType.name == 'unknown' ? '' : p.bloodType.label,
    allergies: p == null ? const [] : splitItems(p.allergies),
    conditions: p == null ? const [] : splitItems(p.chronicConditions),
    medicines: [
      for (final m in meds) m.dose.isEmpty ? m.name : '${m.name} ${m.dose}'
    ],
    contactName: p?.emergencyContactName.trim() ?? '',
    contactPhone: p?.emergencyContactPhone.trim() ?? '',
    callNumber: ref.watch(emergencyNumbersProvider).ambulance,
  );
});

class EmergencyCardPage extends ConsumerStatefulWidget {
  const EmergencyCardPage({super.key});

  @override
  ConsumerState<EmergencyCardPage> createState() => _EmergencyCardPageState();
}

class _EmergencyCardPageState extends ConsumerState<EmergencyCardPage> {
  final _boundary = GlobalKey();
  bool? _cardAr;
  bool _busy = false;

  Future<void> _share() async {
    final s = EmergencyCardStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final share = ref.read(cardImageSharerProvider);
    setState(() => _busy = true);
    try {
      final png = await renderCardPng(_boundary);
      await share(png, EmergencyCardStrings(_cardAr ?? s.ar).shareText);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.shareFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = EmergencyCardStrings.of(context);
    final c = MuiedColors.of(context);
    final cardAr = _cardAr ?? s.ar;
    final data = ref.watch(emergencyCardDataProvider);
    final chosen = ref.watch(emergencyCountryOverrideProvider).value;

    return KitPage(
      title: s.title,
      child: KitList(
        children: [
          Text(s.intro, style: MuiedType.body.copyWith(color: c.inkMuted)),
          const SizedBox(height: Space.l),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.section),
              child: SizedBox(
                width: 220,
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _boundary,
                    child: EmergencyCardView(data: data, ar: cardAr),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.l),
          Text(s.cardLanguage,
              style: MuiedType.label.copyWith(color: c.inkMuted)),
          const SizedBox(height: Space.s),
          SegmentedButton<bool>(
            key: const Key('cardLanguage'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(s.arabic)),
              ButtonSegment(value: false, label: Text(s.english)),
            ],
            selected: {cardAr},
            onSelectionChanged: (v) => setState(() => _cardAr = v.first),
          ),
          const SizedBox(height: Space.l),
          Text(s.country, style: MuiedType.label.copyWith(color: c.inkMuted)),
          const SizedBox(height: Space.s),
          DropdownButton<String?>(
            key: const Key('emergencyCountry'),
            isExpanded: true,
            value: chosen,
            items: [
              DropdownMenuItem(value: null, child: Text(s.countryAuto)),
              DropdownMenuItem(value: 'SA', child: Text(s.countrySa)),
              DropdownMenuItem(value: 'SY', child: Text(s.countrySy)),
              DropdownMenuItem(value: 'OTHER', child: Text(s.countryOther)),
            ],
            onChanged: (v) =>
                ref.read(emergencyCountryOverrideProvider.notifier).set(v),
          ),
          const SizedBox(height: Space.xl),
          KitPrimaryButton(
            key: const Key('shareCard'),
            icon: Icons.ios_share,
            label: s.share,
            onPressed: _busy ? null : _share,
          ),
          const SizedBox(height: Space.m),
          KitSecondaryButton(
            label: s.phoneSteps,
            onPressed: () => context.push('/more/emergency-card/phone-steps'),
          ),
        ],
      ),
    );
  }
}
