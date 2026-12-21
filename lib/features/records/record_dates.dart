import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';

/// Record dates in the app language, falling back to English when the
/// locale's date symbols are not loaded.
extension RecordDates on AppLocalizations {
  String formatShort(DateTime d) => _format(d, (l) => DateFormat.MMMd(l));

  String formatMonth(DateTime d) => _format(d, (l) => DateFormat.yMMMM(l));

  String formatDate(DateTime d) => _format(d, (l) => DateFormat.yMMMd(l));

  String _format(DateTime d, DateFormat Function(String) f) {
    try {
      return f(localeName).format(d);
    } catch (_) {
      return f('en').format(d);
    }
  }
}
