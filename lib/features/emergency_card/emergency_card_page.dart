import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/db/database.dart';
import '../../core/text/split_items.dart';
import '../../core/time/now.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../home/home_data.dart';
import '../more/more_kit.dart';
import '../reminders/data/medicines_repository.dart';
import '../sos/emergency_numbers.dart';
import 'emergency_card_view.dart';

/// Shares a PNG with a short instruction; overridable in tests.
final cardImageSharerProvider =
    Provider<Future<void> Function(Uint8List png, String text)>(
      (ref) =>
          (png, text) => SharePlus.instance.share(
            ShareParams(
              text: text,
              files: [
                XFile.fromData(
                  png,
                  mimeType: 'image/png',
                  name: 'emergency-card.png',
                ),
              ],
              fileNameOverrides: const ['emergency-card.png'],
            ),
          ),
    );

final _cardMedicinesProvider = StreamProvider<List<Medicine>>(
  (ref) => ref
      .watch(medicinesRepositoryProvider)
      .watchActive(ref.watch(todayProvider)),
);

/// Card data from the profile, active medicines and the emergency numbers.
final emergencyCardDataProvider = Provider<EmergencyCardData>((ref) {
  final p = ref.watch(homeProfileProvider).value;
  final meds = ref.watch(_cardMedicinesProvider).value ?? const [];
  return EmergencyCardData(
    name: p?.name.trim() ?? '',
    bloodType: p == null || p.bloodType.name == 'unknown'
        ? ''
        : p.bloodType.label,
    allergies: p == null ? const [] : splitItems(p.allergies),
    conditions: p == null ? const [] : splitItems(p.chronicConditions),
    medicines: [
      for (final m in meds) m.dose.isEmpty ? m.name : '${m.name} ${m.dose}',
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
    final s = context.l10n;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final messenger = ScaffoldMessenger.of(context);
    final share = ref.read(cardImageSharerProvider);
    setState(() => _busy = true);
    try {
      final png = await renderCardPng(_boundary);
      await share(
        png,
        l10nFor((_cardAr ?? ar) ? 'ar' : 'en').emergencyCardShareText,
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(s.emergencyCardShareFailed)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final c = MuiedColors.of(context);
    final cardAr = _cardAr ?? ar;
    final data = ref.watch(emergencyCardDataProvider);
    final chosen = ref.watch(emergencyCountryOverrideProvider).value;

    return KitPage(
      title: s.emergencyCardTitle,
      child: KitList(
        children: [
          Text(
            s.emergencyCardIntro,
            style: MuiedType.body.copyWith(color: c.inkMuted),
          ),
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
          Text(
            s.emergencyCardLanguage,
            style: MuiedType.label.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: Space.s),
          SegmentedButton<bool>(
            key: const Key('cardLanguage'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(s.emergencyCardArabic)),
              ButtonSegment(value: false, label: Text(s.emergencyCardEnglish)),
            ],
            selected: {cardAr},
            onSelectionChanged: (v) => setState(() => _cardAr = v.first),
          ),
          const SizedBox(height: Space.l),
          Text(
            s.emergencyCardCountry,
            style: MuiedType.label.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: Space.s),
          DropdownButton<String?>(
            key: const Key('emergencyCountry'),
            isExpanded: true,
            value: chosen,
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(s.emergencyCardCountryAuto),
              ),
              DropdownMenuItem(
                value: 'SA',
                child: Text(s.emergencyCardCountrySa),
              ),
              DropdownMenuItem(
                value: 'SY',
                child: Text(s.emergencyCardCountrySy),
              ),
              DropdownMenuItem(
                value: 'OTHER',
                child: Text(s.emergencyCardCountryOther),
              ),
            ],
            onChanged: (v) =>
                ref.read(emergencyCountryOverrideProvider.notifier).set(v),
          ),
          const SizedBox(height: Space.xl),
          KitPrimaryButton(
            key: const Key('shareCard'),
            icon: Icons.ios_share,
            label: s.emergencyCardShare,
            onPressed: _busy ? null : _share,
          ),
          const SizedBox(height: Space.m),
          KitSecondaryButton(
            label: s.emergencyCardPhoneSteps,
            onPressed: () => context.push('/more/emergency-card/phone-steps'),
          ),
        ],
      ),
    );
  }
}
