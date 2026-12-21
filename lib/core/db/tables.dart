import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/enums.dart';

/// Stores a list of "HH:mm" strings as a JSON array.
class TimesOfDayConverter extends TypeConverter<List<String>, String> {
  const TimesOfDayConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// Single row table, id is always 1.
class Profiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get name => text().withDefault(const Constant(''))();
  DateTimeColumn get birthDate => dateTime().nullable()();
  TextColumn get sex => textEnum<Sex>().withDefault(
      Constant(Sex.unspecified.name))();
  TextColumn get bloodType => textEnum<BloodType>()
      .withDefault(Constant(BloodType.unknown.name))();
  RealColumn get heightCm => real().nullable()();
  RealColumn get weightKg => real().nullable()();
  TextColumn get allergies => text().withDefault(const Constant(''))();
  TextColumn get chronicConditions =>
      text().withDefault(const Constant(''))();
  TextColumn get emergencyContactName =>
      text().withDefault(const Constant(''))();
  TextColumn get emergencyContactPhone =>
      text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Record')
class Records extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => textEnum<RecordType>()();
  TextColumn get title => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get hospital => text().withDefault(const Constant(''))();
  TextColumn get doctor => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get specialty => text().nullable()();
  TextColumn get complaint => text().nullable()();
  TextColumn get investigations => text().nullable()();
  TextColumn get diagnosis => text().nullable()();
  TextColumn get medication => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get recordId =>
      integer().references(Records, #id, onDelete: KeyAction.cascade)();
  TextColumn get filePath => text()();
  TextColumn get mimeType => text().withDefault(const Constant(''))();
  TextColumn get originalName => text().withDefault(const Constant(''))();
}

class Medicines extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get dose => text().withDefault(const Constant(''))();
  TextColumn get form => text().withDefault(const Constant(''))();
  TextColumn get timesOfDay => text().map(const TimesOfDayConverter())();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  TextColumn get remarks => text().nullable()();
  IntColumn get recordId => integer()
      .nullable()
      .references(Records, #id, onDelete: KeyAction.setNull)();

  // Schema v4: flexible schedules. See ScheduleType for which fields apply.
  TextColumn get scheduleType => textEnum<ScheduleType>()
      .withDefault(Constant(ScheduleType.daily.name))();

  /// everyNDays: repeat every N days (N >= 2), counted from startDate.
  IntColumn get intervalDays => integer().nullable()();

  /// weekdays: bit (DateTime.weekday - 1) set for each day, Monday = bit 0.
  IntColumn get weekdays => integer().nullable()();

  /// everyNHours: repeat every N hours between [hoursFrom] and [hoursUntil].
  IntColumn get intervalHours => integer().nullable()();

  /// everyNHours: first dose of the day, "HH:mm".
  TextColumn get hoursFrom => text().nullable()();

  /// everyNHours: no dose after this time of day, "HH:mm".
  TextColumn get hoursUntil => text().nullable()();

  // Schema v5: refill tracking. Off while [pillsLeft] is null.

  /// Pills (or units) on hand; each taken dose subtracts [pillsPerDose].
  IntColumn get pillsLeft => integer().nullable()();

  /// Units one dose uses.
  IntColumn get pillsPerDose => integer().withDefault(const Constant(1))();

  /// "Running low" once [pillsLeft] drops to this or below.
  IntColumn get refillAt => integer().withDefault(const Constant(7))();
}

class DoseLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get medicineId =>
      integer().references(Medicines, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get scheduledAt => dateTime()();
  DateTimeColumn get takenAt => dateTime().nullable()();
  /// Set when the user chose Skip; a row has at most one of taken/skipped.
  DateTimeColumn get skippedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {medicineId, scheduledAt},
      ];
}

class Appointments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  DateTimeColumn get scheduledAt => dateTime()();
  TextColumn get hospital => text().withDefault(const Constant(''))();
  TextColumn get doctor => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get remindBeforeMinutes =>
      integer().withDefault(const Constant(60))();
  IntColumn get recordId => integer()
      .nullable()
      .references(Records, #id, onDelete: KeyAction.setNull)();
}
