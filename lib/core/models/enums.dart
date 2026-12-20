enum RecordType { visit, lab, prescription, imaging, vaccine, other }

enum BloodType {
  aPos,
  aNeg,
  bPos,
  bNeg,
  abPos,
  abNeg,
  oPos,
  oNeg,
  unknown;

  String get label => switch (this) {
        aPos => 'A+',
        aNeg => 'A-',
        bPos => 'B+',
        bNeg => 'B-',
        abPos => 'AB+',
        abNeg => 'AB-',
        oPos => 'O+',
        oNeg => 'O-',
        unknown => '?',
      };
}

enum Sex { male, female, unspecified }

/// How a medicine repeats. Stored by name; existing rows are [daily].
enum ScheduleType {
  /// Every day at the times in `timesOfDay`.
  daily,

  /// Every `intervalDays` days from the start date, at `timesOfDay`.
  everyNDays,

  /// On the weekdays in the `weekdays` bitmask, at `timesOfDay`.
  weekdays,

  /// Every `intervalHours` hours from `hoursFrom` to `hoursUntil`, each day.
  everyNHours,

  /// No schedule and no alarm; doses are logged by hand.
  asNeeded,
}
