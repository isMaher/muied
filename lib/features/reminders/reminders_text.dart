import '../../core/models/enums.dart';
import '../../l10n/l10n.dart';

/// Reminder strings that need a little logic on top of the ARB messages.
extension RemindersText on AppLocalizations {
  /// "15 minutes", "1 hour", Arabic "قبل ساعتين".
  String remindersRemindOption(int minutes) {
    if (minutes % 1440 == 0) return remindersRemindDays(minutes ~/ 1440);
    if (minutes % 60 == 0) return remindersRemindHours(minutes ~/ 60);
    return remindersRemindMinutes(minutes);
  }

  String remindersScheduleType(ScheduleType t) => switch (t) {
    ScheduleType.daily => remindersScheduleDaily,
    ScheduleType.everyNDays => remindersScheduleEveryNDays,
    ScheduleType.weekdays => remindersScheduleWeekdays,
    ScheduleType.everyNHours => remindersScheduleEveryNHours,
    ScheduleType.asNeeded => remindersScheduleAsNeeded,
  };

  /// Notification body: the medicine name, with its dose when set.
  String remindersNotifDoseBody(String name, String dose) =>
      dose.isEmpty ? name : '$name - $dose';
}
