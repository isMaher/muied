import 'package:go_router/go_router.dart';

import 'appointment_form_page.dart';
import 'medicine_form_page.dart';

export 'reminders_page.dart' show RemindersPage;
export 'reminders_sync.dart'
    show
        initReminders,
        resyncOnDoseLog,
        resyncOnLocaleChange,
        resyncOnLockChange,
        resyncOnResume;

int? _recordId(GoRouterState state) =>
    int.tryParse(state.uri.queryParameters['recordId'] ?? '');

/// Child routes of `/reminders` (paths are relative to it).
List<GoRoute> remindersSubRoutes() => [
  GoRoute(
    path: 'medicine/new',
    builder: (_, state) => MedicineFormPage(recordId: _recordId(state)),
  ),
  GoRoute(
    path: 'medicine/:id',
    builder: (_, state) => MedicineFormPage(
      medicineId: int.tryParse(state.pathParameters['id'] ?? ''),
    ),
  ),
  GoRoute(
    path: 'appointment/new',
    builder: (_, state) => AppointmentFormPage(recordId: _recordId(state)),
  ),
  GoRoute(
    path: 'appointment/:id',
    builder: (_, state) => AppointmentFormPage(
      appointmentId: int.tryParse(state.pathParameters['id'] ?? ''),
    ),
  ),
];
