/// Splits a stored list ("a, b" or "أ، ب") into trimmed items.
List<String> splitItems(String raw) => raw
    .split(RegExp(r'[,،;؛\n]'))
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .toList();
