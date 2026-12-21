import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/l10n.dart';
import 'tiles.dart';
import 'tokens.dart';

/// Routes opened by the add sheet.
abstract final class AddRoutes {
  static const record = '/records/new';
  static const medicine = '/reminders/medicine/new';
  static const appointment = '/reminders/appointment/new';
}

/// Opens the "Add" bottom sheet with labeled choices and pushes the chosen
/// form. Replaces the FAB plus. Completes when the sheet closes.
Future<void> showAddSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final route = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => const AddSheet(),
  );
  if (route != null) router.push(route);
}

/// Sheet content. Pops with the chosen route. Use [showAddSheet].
class AddSheet extends StatelessWidget {
  const AddSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    Widget choice(
      String key,
      IconData icon,
      String title,
      String hint,
      String route,
    ) => MuiedTile(
      key: ValueKey(key),
      icon: icon,
      title: title,
      subtitle: hint,
      subtitleMaxLines: 2,
      showChevron: true,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: Space.screen,
        vertical: Space.l,
      ),
      onTap: () => Navigator.of(context).pop(route),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(bottom: Space.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.screen,
                0,
                Space.screen,
                Space.s,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l.uiAdd,
                  style: MuiedType.title.copyWith(color: c.ink),
                ),
              ),
            ),
            choice(
              'add-record',
              Icons.description_outlined,
              l.uiAddRecord,
              l.uiAddRecordHint,
              AddRoutes.record,
            ),
            const Divider(indent: 72),
            choice(
              'add-medicine',
              Icons.medication_outlined,
              l.uiAddMedicine,
              l.uiAddMedicineHint,
              AddRoutes.medicine,
            ),
            const Divider(indent: 72),
            choice(
              'add-appointment',
              Icons.event_outlined,
              l.uiAddAppointment,
              l.uiAddAppointmentHint,
              AddRoutes.appointment,
            ),
          ],
        ),
      ),
    );
  }
}
