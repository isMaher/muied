import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/records/search_normalize.dart';

void main() {
  test('folds hamza, ta marbuta, alef maqsura, tashkeel and tatweel', () {
    expect(normalizeForSearch('أحمد'), normalizeForSearch('احمد'));
    expect(normalizeForSearch('إبراهيم'), 'ابراهيم');
    expect(normalizeForSearch('آمنة'), 'امنه');
    expect(normalizeForSearch('مُحَمَّد'), 'محمد');
    expect(normalizeForSearch('عـــلي'), 'علي');
    expect(normalizeForSearch('موسى'), 'موسي');
  });

  test('lowercases accented Latin', () {
    expect(normalizeForSearch('Élodie'), 'élodie');
    expect(normalizeForSearch('élodie'), normalizeForSearch('Élodie'));
  });
}
