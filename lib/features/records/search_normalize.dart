/// Lowercases and folds Arabic/Latin variants so search ignores diacritics
/// (tashkeel, tatweel), hamza forms, ta marbuta and alef maqsura.
String normalizeForSearch(String input) {
  final buf = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    if ((rune >= 0x064B && rune <= 0x065F) || rune == 0x0640) continue;
    switch (rune) {
      case 0x0623: // أ
      case 0x0625: // إ
      case 0x0622: // آ
      case 0x0671: // ٱ
        buf.writeCharCode(0x0627); // ا
      case 0x0629: // ة
        buf.writeCharCode(0x0647); // ه
      case 0x0649: // ى
        buf.writeCharCode(0x064A); // ي
      default:
        buf.writeCharCode(rune);
    }
  }
  return buf.toString();
}
