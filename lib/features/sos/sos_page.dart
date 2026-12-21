import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../core/platform/uri_launcher.dart';
import '../../core/text/bidi.dart';
import '../../core/time/now.dart';
import '../../l10n/l10n.dart';
import '../../ui/fit_words.dart';
import '../../ui/tokens.dart';
import '../home/home_data.dart';
import '../more/more_kit.dart';
import '../reminders/data/medicines_repository.dart';
import 'emergency_numbers.dart';

final _sosMedicinesProvider = StreamProvider<List<Medicine>>(
  (ref) => ref
      .watch(medicinesRepositoryProvider)
      .watchActive(ref.watch(todayProvider)),
);

class SosPage extends ConsumerWidget {
  const SosPage({super.key});

  Future<void> _call(BuildContext context, WidgetRef ref, String number) async {
    final ok = await ref.read(uriLauncherProvider)(
      Uri(scheme: 'tel', path: number),
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.sosCallFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final c = MuiedColors.of(context);
    final profile = ref.watch(homeProfileProvider).value;
    final meds = ref.watch(_sosMedicinesProvider).value ?? const [];
    final numbers = [
      for (final n in ref.watch(emergencyNumbersProvider).numbers)
        (n.number, n.label(ar: ar)),
    ];

    String orNone(String? v) => (v == null || v.trim().isEmpty) ? s.sosNone : v;
    final bloodKnown =
        profile != null && profile.bloodType != BloodType.unknown;
    final blood = bloodKnown ? profile.bloodType.label : s.sosBloodUnknown;
    final phone = profile?.emergencyContactPhone.trim() ?? '';
    final contactName = profile?.emergencyContactName.trim() ?? '';
    final medsText = meds.isEmpty
        ? s.sosNone
        : meds
              .map((m) => m.dose.isEmpty ? m.name : '${m.name} ${m.dose}')
              .join('، ');

    return KitPage(
      title: s.sosTitle,
      band: c.danger,
      onBand: c.onDanger,
      child: KitList(
        children: [
          Text(
            s.sosTapToCall,
            style: MuiedType.body.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: Space.l),
          _NumberGrid(numbers: numbers, onCall: (n) => _call(context, ref, n)),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            _ContactCallTile(
              title: s.sosCallContact,
              name: contactName,
              phone: phone,
              onTap: () => _call(context, ref, phone),
            ),
          ],
          const SizedBox(height: Space.x3),
          Semantics(
            header: true,
            child: Text(
              s.sosEmergencyCard,
              style: MuiedType.headline.copyWith(color: c.ink),
            ),
          ),
          const SizedBox(height: Space.m),
          _MedicalIdCard(
            name: profile?.name.trim() ?? '',
            blood: blood,
            bloodKnown: bloodKnown,
            bloodLabel: s.sosBloodType,
            fields: [
              (s.sosAllergies, orNone(profile?.allergies)),
              (s.sosConditions, orNone(profile?.chronicConditions)),
              (s.sosMedicines, medsText),
            ],
          ),
        ],
      ),
    );
  }
}

/// Large solid coral tiles, two per row, number first.
class _NumberGrid extends StatelessWidget {
  const _NumberGrid({required this.numbers, required this.onCall});
  final List<(String, String)> numbers;
  final void Function(String) onCall;

  @override
  Widget build(BuildContext context) {
    Widget tile((String, String) n) => Expanded(
      child: _EmergencyTile(
        number: n.$1,
        label: n.$2,
        onTap: () => onCall(n.$1),
      ),
    );
    // At large text the numbers and labels shrink only as far as needed
    // to keep each word whole inside its tile.
    return LayoutBuilder(
      builder: (context, box) {
        final inner = (box.maxWidth - Space.m) / 2 - 2 * Space.l;
        final scaler = fitWordsScaler(context, [
          for (final n in numbers) ...[
            (n.$1, _EmergencyTile.numberStyle),
            (n.$2, _EmergencyTile.labelStyle),
          ],
        ], inner);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: _grid(tile),
        );
      },
    );
  }

  Widget _grid(Widget Function((String, String)) tile) {
    return Column(
      children: [
        for (var i = 0; i < numbers.length; i += 2) ...[
          if (i > 0) const SizedBox(height: Space.m),
          // Both tiles in a row take the taller one's height, so large
          // text grows the row instead of overflowing it.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(numbers[i]),
                const SizedBox(width: Space.m),
                if (i + 1 < numbers.length)
                  tile(numbers[i + 1])
                else
                  const Spacer(),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _EmergencyTile extends StatelessWidget {
  const _EmergencyTile({
    required this.number,
    required this.label,
    required this.onTap,
  });
  final String number, label;
  final VoidCallback onTap;

  static final numberStyle = MuiedType.number.copyWith(
    fontSize: 34,
    height: 1.1,
  );
  static final labelStyle = MuiedType.label.copyWith(
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final fg = c.onDanger;
    // Read as one action: "Call 997, Ambulance".
    return Semantics(
      container: true,
      button: true,
      label: context.l10n.a11yCallNumber(number, label),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: c.danger,
        borderRadius: BorderRadius.circular(Radii.section),
        child: InkWell(
          key: ValueKey('sos-$number'),
          borderRadius: BorderRadius.circular(Radii.section),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 112),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.call, size: 20, color: fg.withValues(alpha: 0.85)),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        number,
                        textDirection: TextDirection.ltr,
                        style: numberStyle.copyWith(color: fg),
                      ),
                      Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle.copyWith(color: fg),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactCallTile extends StatelessWidget {
  const _ContactCallTile({
    required this.title,
    required this.name,
    required this.phone,
    required this.onTap,
  });
  final String title, name, phone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: c.dangerSoft,
        borderRadius: BorderRadius.circular(Radii.section),
        child: InkWell(
          key: const Key('sos-contact'),
          borderRadius: BorderRadius.circular(Radii.section),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(Space.l),
            child: Row(
              children: [
                Icon(Icons.call_outlined, color: c.danger),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: MuiedType.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        [
                          name,
                          ltrIsolate(phone),
                        ].where((e) => e.isNotEmpty).join(' · '),
                        key: const Key('sos-contact-text'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.label.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Readable at a glance: blood type large at the start, then the facts.
class _MedicalIdCard extends StatelessWidget {
  const _MedicalIdCard({
    required this.name,
    required this.blood,
    required this.bloodKnown,
    required this.bloodLabel,
    required this.fields,
  });
  final String name, blood, bloodLabel;
  final bool bloodKnown;
  final List<(String, String)> fields;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.section),
        border: Border.all(color: c.line),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(Space.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.dangerSoft,
                    borderRadius: BorderRadius.circular(Radii.control),
                  ),
                  padding: const EdgeInsetsDirectional.all(Space.xs),
                  // "A+" is Latin with a trailing sign: keep it LTR so RTL
                  // does not show "+A". "Unknown" shrinks to fit the box.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      blood,
                      key: const Key('sos-blood'),
                      textDirection: bloodKnown ? TextDirection.ltr : null,
                      style: MuiedType.number.copyWith(
                        fontSize: bloodKnown ? 28 : 16,
                        color: c.danger,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Space.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (name.isNotEmpty)
                        FitWords(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: MuiedType.headline.copyWith(color: c.ink),
                        ),
                      Text(
                        bloodLabel,
                        style: MuiedType.label.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            for (final f in fields) ...[
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: Space.m,
                ),
                child: Divider(height: 1, color: c.line),
              ),
              Text(f.$1, style: MuiedType.caption.copyWith(color: c.inkMuted)),
              const SizedBox(height: 2),
              Text(
                f.$2,
                style: MuiedType.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
