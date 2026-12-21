import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/sos/emergency_numbers.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<String> _nums(EmergencyNumbers n) => [for (final e in n.numbers) e.number];

Future<EmergencyNumbers> _read(
  String? device, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final c = ProviderContainer(
    overrides: [deviceCountryProvider.overrideWithValue(device)],
  );
  addTearDown(c.dispose);
  await c.read(emergencyCountryOverrideProvider.future);
  return c.read(emergencyNumbersProvider);
}

void main() {
  test('Saudi device gets 997 998 999 911', () async {
    final n = await _read('SA');
    expect(_nums(n), ['997', '998', '999', '911']);
    expect(n.ambulance, '997');
  });

  test('Syrian device gets 110 113 112', () async {
    final n = await _read('sy');
    expect(_nums(n), ['110', '113', '112']);
    expect(n.ambulance, '110');
  });

  test('unknown or missing country falls back to 112', () async {
    expect(_nums(await _read('FR')), ['112']);
    expect((await _read(null)).ambulance, '112');
  });

  test('manual choice beats the device country and persists', () async {
    final n = await _read('SA', prefs: {'emergencyCountry': 'SY'});
    expect(n.ambulance, '110');

    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(
      overrides: [deviceCountryProvider.overrideWithValue('SA')],
    );
    addTearDown(c.dispose);
    await c.read(emergencyCountryOverrideProvider.future);
    await c.read(emergencyCountryOverrideProvider.notifier).set('OTHER');
    expect(c.read(emergencyNumbersProvider).ambulance, '112');
    expect(
      (await SharedPreferences.getInstance()).getString('emergencyCountry'),
      'OTHER',
    );
    await c.read(emergencyCountryOverrideProvider.notifier).set(null);
    expect(c.read(emergencyNumbersProvider).ambulance, '997');
  });

  test('labels exist in both languages', () {
    for (final e in saudiArabia.numbers) {
      expect(e.label(ar: false), isNotEmpty);
      expect(e.label(ar: true), isNotEmpty);
    }
  });
}
