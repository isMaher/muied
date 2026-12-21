import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../app/settings.dart';

/// A date in the Umm al-Qura calendar (Saudi official Hijri).
typedef HijriDate = ({int year, int month, int day});

/// Converts the calendar day of [d] to Umm al-Qura. The time of day is ignored.
HijriDate toHijri(DateTime d) {
  final h = HijriCalendar.fromDate(DateTime(d.year, d.month, d.day));
  return (year: h.hYear, month: h.hMonth, day: h.hDay);
}

const _monthsAr = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', //
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
];
const _monthsEn = [
  'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Ula', //
  'Jumada al-Akhirah', 'Rajab', 'Shaban', 'Ramadan', 'Shawwal',
  'Dhu al-Qadah', 'Dhu al-Hijjah',
];

/// "6 رجب 1448 هـ" / "6 Rajab 1448 AH", always with Western digits.
/// [withYear] false gives "6 رجب" / "6 Rajab" for tight rows.
String formatHijri(DateTime d, {required bool ar, bool withYear = true}) {
  final h = toHijri(d);
  final month = (ar ? _monthsAr : _monthsEn)[h.month - 1];
  if (!withYear) return '${h.day} $month';
  return '${h.day} $month ${h.year} ${ar ? 'هـ' : 'AH'}';
}

/// "[hijri] · [gregorian]" when [show], else [gregorian] unchanged.
String withHijri(
  String gregorian,
  DateTime d, {
  required bool ar,
  required bool show,
  bool withYear = true,
}) => show
    ? '${formatHijri(d, ar: ar, withYear: withYear)} · $gregorian'
    : gregorian;

/// The saved choice, or the default: on in Arabic, off in English.
bool hijriOn(bool? saved, String languageCode) => saved ?? languageCode == 'ar';

/// Adds the Hijri date to an already formatted [gregorian] date when the
/// user has Hijri turned on. Rebuilds when the setting changes.
String dateWithHijri(
  BuildContext context,
  WidgetRef ref,
  DateTime d,
  String gregorian, {
  bool withYear = true,
}) {
  final saved = ref.watch(settingsProvider.select((s) => s.value?.showHijri));
  final lang = Localizations.localeOf(context).languageCode;
  return withHijri(
    gregorian,
    d,
    ar: lang == 'ar',
    show: hijriOn(saved, lang),
    withYear: withYear,
  );
}
