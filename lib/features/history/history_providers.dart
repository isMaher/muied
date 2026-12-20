import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../reminders/reminders_sync.dart' show reminderClockProvider;
import 'adherence.dart';
import 'history_repository.dart';

enum HistoryRange {
  week(7),
  month(30),
  quarter(90);

  const HistoryRange(this.days);
  final int days;
}

class HistoryRangeNotifier extends Notifier<HistoryRange> {
  @override
  HistoryRange build() => HistoryRange.week;

  void set(HistoryRange r) => state = r;
}

final historyRangeProvider =
    NotifierProvider<HistoryRangeNotifier, HistoryRange>(
      HistoryRangeNotifier.new,
    );

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => HistoryRepository(ref.watch(appDatabaseProvider)),
);

final _historyMedicinesProvider = StreamProvider<List<Medicine>>(
  (ref) => ref.watch(historyRepositoryProvider).watchMedicines(),
);

/// Logs from the first day of the longest range to the end of today.
final _historyLogsProvider = StreamProvider<List<DoseLog>>((ref) {
  final now = ref.watch(reminderClockProvider)().toLocal();
  final from = DateTime(
    now.year,
    now.month,
    now.day - (HistoryRange.quarter.days - 1),
  );
  final to = DateTime(now.year, now.month, now.day + 1);
  return ref.watch(historyRepositoryProvider).watchLogsBetween(from, to);
});

/// Adherence for the selected range.
final historySummaryProvider = Provider<AsyncValue<AdherenceSummary>>((ref) {
  final range = ref.watch(historyRangeProvider);
  final meds = ref.watch(_historyMedicinesProvider);
  final logs = ref.watch(_historyLogsProvider);
  if (meds.hasError) return AsyncError(meds.error!, meds.stackTrace!);
  if (logs.hasError) return AsyncError(logs.error!, logs.stackTrace!);
  if (!meds.hasValue || !logs.hasValue) return const AsyncLoading();
  return AsyncData(
    adherenceSummary(
      medicines: meds.requireValue,
      logs: logs.requireValue,
      now: ref.read(reminderClockProvider)(),
      days: range.days,
    ),
  );
});
