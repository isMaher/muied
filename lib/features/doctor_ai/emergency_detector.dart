import '../records/search_normalize.dart';
import 'emergency_phrases.dart';

/// What kind of emergency a message hints at. [selfHarm] wins over [medical].
enum EmergencyKind { none, medical, selfHarm }

// Phrases live in emergency_phrases.dart; they go through [_fold] before
// matching, so hamza, alef, taa marbuta, alef maqsura and diacritic variants
// all match.
final _medicalPatterns = emergencyMedicalPhrases.map(_pattern).toList();
final _selfHarmPatterns = emergencySelfHarmPhrases.map(_pattern).toList();
final _figurativePatterns =
    emergencyFigurativePhrases.map(_pattern).toList();

/// Folds on top of [normalizeForSearch]: hamza on ya/waw, curly apostrophes,
/// and runs of spaces.
String _fold(String input) =>
    normalizeForSearch(input)
        .replaceAll('ئ', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ء', '')
        .replaceAll(RegExp('[’‘`]'), "'")
        .replaceAll(RegExp(r'\s+'), ' ');

/// Latin phrases match on word edges ("stroke" not in "strokes"); Arabic
/// phrases match anywhere, since prefixes such as و ف ب ال attach to words.
/// A trailing '#' makes the phrase end a word in any script.
RegExp _pattern(String phrase) {
  final wholeEnd = phrase.endsWith('#');
  final body = wholeEnd ? phrase.substring(0, phrase.length - 1) : phrase;
  final p = RegExp.escape(_fold(body));
  if (!wholeEnd) return RegExp(r'(?<![a-z])' + p + r'(?![a-z])');
  return RegExp(r'(?<![a-z])' + p + r'(?![\p{L}\p{N}])', unicode: true);
}

EmergencyKind detectEmergency(String text) {
  var t = _fold(text);
  for (final p in _figurativePatterns) {
    t = t.replaceAll(p, ' ');
  }
  if (_selfHarmPatterns.any((p) => p.hasMatch(t))) {
    return EmergencyKind.selfHarm;
  }
  if (_medicalPatterns.any((p) => p.hasMatch(t))) return EmergencyKind.medical;
  return EmergencyKind.none;
}

bool looksLikeEmergency(String text) =>
    detectEmergency(text) != EmergencyKind.none;
