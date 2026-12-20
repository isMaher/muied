import 'package:intl/intl.dart';

/// Picks the Arabic plural form of [n] by the CLDR rules (via intl):
/// one (1), two (2), few (3–10), many (11–99), other (0, 100+).
/// Digits stay Western, as intl's `ar` locale formats them.
String arPlural(
  int n, {
  required String one,
  required String two,
  required String few,
  required String many,
  required String other,
}) => Intl.plural(
  n,
  locale: 'ar',
  zero: other,
  one: one,
  two: two,
  few: few,
  many: many,
  other: other,
);
