import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String lang) =>
    jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@')).toSet();

void main() {
  final en = _arb('en');
  final ar = _arb('ar');

  test('every ARB key exists in both English and Arabic', () {
    final enKeys = _messageKeys(en);
    final arKeys = _messageKeys(ar);
    expect(enKeys.difference(arKeys), isEmpty, reason: 'missing in app_ar.arb');
    expect(arKeys.difference(enKeys), isEmpty, reason: 'missing in app_en.arb');
  });

  test('no ARB message is empty', () {
    for (final arb in [en, ar]) {
      for (final k in _messageKeys(arb)) {
        expect((arb[k] as String).trim(), isNotEmpty, reason: k);
      }
    }
  });

  test('Arabic messages use every declared placeholder', () {
    for (final k in _messageKeys(en)) {
      final meta = en['@$k'];
      if (meta is! Map || meta['placeholders'] is! Map) continue;
      final names = (meta['placeholders'] as Map).keys.cast<String>();
      final text = ar[k] as String;
      for (final n in names) {
        expect(text, contains(n), reason: '$k should use {$n} in Arabic');
      }
    }
  });
}
