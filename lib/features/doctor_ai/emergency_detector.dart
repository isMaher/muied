import '../records/search_normalize.dart';

/// What kind of emergency a message hints at. [selfHarm] wins over [medical].
enum EmergencyKind { none, medical, selfHarm }

/// Phrases are written naturally; they go through [_fold] before matching,
/// so hamza, alef, taa marbuta, alef maqsura and diacritic variants all match.
const _medical = [
  // English
  'chest pain', 'chest pains', 'pain in my chest', 'chest tightness',
  "can't breathe", 'cant breathe', 'cannot breathe', 'can not breathe',
  'not breathing', 'stopped breathing', 'difficulty breathing',
  'struggling to breathe', 'choking',
  'unconscious', 'passed out', 'fainted', 'unresponsive', 'not responding',
  'overdose', 'overdosed', 'took too many pills',
  'severe bleeding', 'heavy bleeding', 'bleeding heavily',
  "won't stop bleeding", 'wont stop bleeding',
  'stroke', 'heart attack', 'seizure', 'seizures', 'convulsions',
  'anaphylaxis', 'anaphylactic', 'severe allergic reaction',
  'throat is swelling', 'throat swelling', 'face drooping', 'slurred speech',
  'poisoning', 'poisoned',
  // Arabic: MSA and Saudi / Gulf forms
  'ألم في الصدر', 'ألم بالصدر', 'ألم صدري', 'ألم بصدري', 'ألم في صدري',
  'وجع في الصدر', 'وجع بالصدر', 'وجع في صدري', 'وجع بصدري', 'صدري يوجعني',
  'لا أستطيع التنفس', 'لا أقدر أتنفس', 'ما أقدر أتنفس', 'ما اقدر اتنفس',
  'مو قادر أتنفس', 'مب قادر أتنفس', 'ماني قادر أتنفس', 'ما أعرف أتنفس',
  'ما يقدر يتنفس', 'لا يتنفس', 'ما يتنفس', 'ما تتنفس',
  'ضيق تنفس شديد', 'ضيق شديد في التنفس', 'صعوبة في التنفس',
  'صعوبة بالتنفس', 'صعوبة التنفس', 'أختنق', 'يختنق', 'تختنق', 'اختناق',
  'فقدان الوعي', 'فقد الوعي', 'فاقد الوعي', 'فاقدة الوعي',
  'أغمي عليه', 'أغمي عليها', 'أغمي علي', 'مغمى عليه', 'مغمى عليها',
  'طاح مغمى', 'ما يستجيب',
  'جرعة زائدة', 'جرعة زايدة',
  'نزيف شديد', 'نزيف قوي', 'ينزف بقوة', 'ينزف بشدة', 'النزيف ما وقف',
  'جلطة', 'سكتة دماغية', 'نوبة قلبية', 'أزمة قلبية',
  'تشنج', 'نوبة صرع',
  'حساسية شديدة', 'تورم الحلق', 'انتفاخ الحلق', 'تورم في الحلق',
  'تسمم',
];

const _selfHarm = [
  // English
  'suicide', 'suicidal', 'kill myself', 'killing myself', 'end my life',
  'ending my life', 'take my own life', 'want to die', 'wanna die',
  'wish i was dead', 'wish i were dead', 'better off dead',
  'hurt myself', 'hurting myself', 'harm myself', 'self harm', 'self-harm',
  'cut myself', 'cutting myself', 'no reason to live',
  // Arabic: MSA and Saudi / Gulf forms
  'انتحار', 'انتحر', 'أنتحر', 'قتل نفسي', 'أقتل نفسي',
  'أريد أن أموت', 'أريد الموت', 'أبي أموت', 'أبغى أموت', 'ابغا اموت',
  'ودي أموت', 'نفسي أموت', 'أتمنى الموت', 'أتمنى أموت',
  'أنهي حياتي', 'إنهاء حياتي', 'أخلص على نفسي',
  'أؤذي نفسي', 'أذية نفسي', 'أجرح نفسي', 'أضر نفسي',
  'لا أريد أن أعيش', 'ما أبي أعيش', 'ما ابغى اعيش', 'مابي اعيش',
  'تعبت من الحياة', 'ما لي داعي أعيش',
];

final _medicalPatterns = _medical.map(_pattern).toList();
final _selfHarmPatterns = _selfHarm.map(_pattern).toList();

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
RegExp _pattern(String phrase) {
  final p = RegExp.escape(_fold(phrase));
  return RegExp(r'(?<![a-z])' + p + r'(?![a-z])');
}

EmergencyKind detectEmergency(String text) {
  final t = _fold(text);
  if (_selfHarmPatterns.any((p) => p.hasMatch(t))) {
    return EmergencyKind.selfHarm;
  }
  if (_medicalPatterns.any((p) => p.hasMatch(t))) return EmergencyKind.medical;
  return EmergencyKind.none;
}

bool looksLikeEmergency(String text) =>
    detectEmergency(text) != EmergencyKind.none;
