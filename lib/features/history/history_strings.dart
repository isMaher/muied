import 'package:flutter/widgets.dart';

import 'adherence.dart';

/// Strings for the history feature (en + ar).
class HistoryStrings {
  const HistoryStrings._(this._ar);

  final bool _ar;

  static const _en = HistoryStrings._(false);
  static const _arabic = HistoryStrings._(true);

  static HistoryStrings of(BuildContext context) =>
      byCode(Localizations.localeOf(context).languageCode);

  static HistoryStrings byCode(String code) => code == 'ar' ? _arabic : _en;

  String _t(String en, String ar) => _ar ? ar : en;

  String get title => _t('History', 'السجل');
  String get open => _t('History', 'السجل');
  String _arDays(int n) => n <= 10 ? '$n أيام' : '$n يوماً';
  String days(int n) => _t('$n days', _arDays(n));
  String get yourWeek => _t('Your week', 'أسبوعك');
  String lastDays(int n) => _t('Last $n days', 'آخر ${_arDays(n)}');
  String percent(int n) => _t('$n%', '$n٪');
  String takenOf(int taken, int due) => _ar
      ? 'أخذت $taken من $due ${due == 1 ? 'جرعة' : 'جرعات'}'
      : '$taken of $due ${due == 1 ? 'dose' : 'doses'} taken';
  String get empty => _t(
    'Your doses will show here once a medicine reminder is due.',
    'ستظهر جرعاتك هنا بعد حلول موعد أول تذكير دواء.',
  );
  String get medicines => _t('Medicines', 'الأدوية');
  String get loadError =>
      _t('Could not load your history.', 'تعذر تحميل السجل.');

  String status(DayStatus s, int taken, int due) => switch (s) {
    DayStatus.taken => _t('taken', 'أُخذت'),
    DayStatus.partial => _t('$taken of $due taken', 'أُخذت $taken من $due'),
    DayStatus.missed => _t('missed', 'فاتت'),
    DayStatus.upcoming => _t('due later', 'لاحقاً'),
    DayStatus.none => _t('no doses', 'لا جرعات'),
  };

  String legend(DayStatus s) => switch (s) {
    DayStatus.taken => _t('All taken', 'أُخذت كلها'),
    DayStatus.partial => _t('Some taken', 'أُخذ بعضها'),
    DayStatus.missed => _t('Missed', 'فاتت'),
    DayStatus.upcoming => _t('Due later', 'لاحقاً'),
    DayStatus.none => _t('No doses', 'لا جرعات'),
  };
}
