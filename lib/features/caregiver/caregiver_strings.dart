/// Strings for the caregiver status share (en + ar). Takes a language code
/// so the message builder stays free of Flutter.
class CaregiverStrings {
  const CaregiverStrings._(this._ar);

  final bool _ar;

  static const _en = CaregiverStrings._(false);
  static const _arabic = CaregiverStrings._(true);

  static CaregiverStrings byCode(String code) => code == 'ar' ? _arabic : _en;

  bool get isArabic => _ar;

  String _t(String en, String ar) => _ar ? ar : en;

  // Sheet.
  String get shareAction => _t('Share status', 'مشاركة الحالة');
  String get sheetTitle => _t('Share with family', 'مشاركة مع العائلة');
  String get today => _t("Today's status", 'حالة اليوم');
  String get todayHint =>
      _t('Doses taken, missed and next', 'الجرعات المأخوذة والفائتة والقادمة');
  String get week => _t('Weekly summary', 'ملخص الأسبوع');
  String get weekHint =>
      _t('Doses taken over the last 7 days', 'الجرعات المأخوذة في آخر 7 أيام');
  String get privacy => _t(
    'This shares medicine names with the person you choose.',
    'هذا يشارك أسماء أدويتك مع الشخص الذي تختاره.',
  );

  // Message.
  String get appName => _t('Muied', 'مُعِدّ');

  /// Arabic count phrase for doses: 1 and 2 use the singular and dual.
  String _arDoses(int n) => switch (n) {
    1 => 'جرعة واحدة',
    2 => 'جرعتين',
    >= 3 && <= 10 => '$n جرعات',
    _ => '$n جرعة',
  };

  String _enDoses(int n) => n == 1 ? '1 dose' : '$n doses';

  String get nothingDueToday =>
      _t('No doses due yet today.', 'لا جرعات مستحقة حتى الآن اليوم.');

  String allTakenToday(int n) => _ar
      ? (n == 1
            ? 'أُخذت الجرعة المستحقة حتى الآن.'
            : 'أُخذت كل الجرعات المستحقة حتى الآن، وعددها $n.')
      : (n == 1
            ? 'The 1 dose due so far is taken.'
            : 'All $n doses due so far are taken.');

  String takenOf(int taken, int due) => _ar
      ? (due == 1
            ? 'لم تُؤخذ الجرعة المستحقة.'
            : 'أُخذت $taken من ${_arDoses(due)}.')
      : '$taken of ${_enDoses(due)} taken.';

  String missed(List<String> items, int more) {
    final list = items.join(_t(', ', '، '));
    if (more == 0) return _t('Missed: $list.', 'فائتة: $list.');
    return _t('Missed: $list and $more more.', 'فائتة: $list و$more غيرها.');
  }

  String next(String what, {required bool tomorrow}) => tomorrow
      ? _t('Next: $what tomorrow.', 'التالي: $what غداً.')
      : _t('Next: $what.', 'التالي: $what.');

  String get nothingDueWeek =>
      _t('No doses were due.', 'لم تكن هناك جرعات مستحقة.');

  String allTakenWeek(int n) => _ar
      ? (n == 1
            ? 'أُخذت الجرعة المستحقة.'
            : 'أُخذت كل الجرعات المستحقة، وعددها $n.')
      : (n == 1 ? 'The 1 dose due was taken.' : 'All $n doses due were taken.');

  String takenOfWeek(int taken, int due, int pct) => _ar
      ? (due == 1
            ? 'لم تُؤخذ الجرعة المستحقة.'
            : 'أُخذت $taken من ${_arDoses(due)} ($pct٪).')
      : '$taken of ${_enDoses(due)} taken ($pct%).';

  /// "Metformin (3)" style entry for the weekly missed list.
  String missedCount(String name, int n) => '$name ($n)';
}
