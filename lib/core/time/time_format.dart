import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Arabic dates use Western digits, the same as times and numbers
/// (intl's `ar` NumberFormat and Material's time format). Call once at start.
void useWesternDigits() => DateFormat.useNativeDigitsByDefaultFor('ar', false);

/// Time of day in the app locale, 12- or 24-hour as the device is set.
String formatTime(BuildContext context, DateTime t) =>
    formatTimeOfDay(context, TimeOfDay.fromDateTime(t));

String formatTimeOfDay(BuildContext context, TimeOfDay t) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      t,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// "Jun 17 8:00 PM" / "Jun 17 20:00", following the same 12/24h rule.
String formatDateTime(BuildContext context, DateTime t) {
  final lang = Localizations.localeOf(context).toString();
  return '${DateFormat.MMMd(lang).format(t)} ${formatTime(context, t)}';
}
