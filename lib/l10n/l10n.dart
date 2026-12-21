import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Strings for [languageCode] without a BuildContext: background isolates,
/// notifications, PDFs and share text. Other languages fall back to English.
AppLocalizations l10nFor(String languageCode) =>
    lookupAppLocalizations(Locale(languageCode == 'ar' ? 'ar' : 'en'));
