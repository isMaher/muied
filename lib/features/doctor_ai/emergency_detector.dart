const _phrases = [
  'chest pain',
  "can't breathe",
  'can’t breathe',
  'cannot breathe',
  'unconscious',
  'suicide',
  'overdose',
  'severe bleeding',
  'stroke',
  'heart attack',
  'ألم في الصدر',
  'لا أستطيع التنفس',
  'ضيق تنفس شديد',
  'فقدان الوعي',
  'انتحار',
  'جرعة زائدة',
  'نزيف شديد',
  'جلطة',
];

bool looksLikeEmergency(String text) {
  final t = text.toLowerCase();
  return _phrases.any(t.contains);
}
