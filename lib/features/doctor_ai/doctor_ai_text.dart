import '../../l10n/l10n.dart';

/// Doctor.AI strings that need a little logic on top of the ARB messages.
extension DoctorAiText on AppLocalizations {
  /// Shown under the header title when the title is translated
  /// («المساعد» with "Doctor.AI" under it).
  String? get doctorAiHeaderSubtitle =>
      doctorAiHeaderTitle == doctorAiTitle ? null : doctorAiTitle;

  String doctorAiConsentWhereFor(String service, {required bool us}) =>
      us ? doctorAiConsentWhereUs(service) : doctorAiConsentWhere(service);

  String doctorAiConsentGivenOn(DateTime at) => doctorAiConsentGiven(
    '${at.year}-${at.month.toString().padLeft(2, '0')}-'
    '${at.day.toString().padLeft(2, '0')}',
  );

  List<String> get doctorAiStarters => [
    doctorAiStarter1,
    doctorAiStarter2,
    doctorAiStarter3,
    doctorAiStarter4,
  ];

  String doctorAiErrorFor(String? detail) => switch (detail) {
    'API key is missing or invalid' => doctorAiInvalidKey,
    'Free limit reached, try again later' => doctorAiRateLimited,
    'Doctor.AI took too long to answer' => doctorAiTimedOut,
    'Doctor.AI sent no answer' => doctorAiEmptyAnswer,
    _ => doctorAiErrorMessage,
  };
}
