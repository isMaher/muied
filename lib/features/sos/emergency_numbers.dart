import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum EmergencyService { ambulance, fire, police, unified }

class EmergencyNumber {
  const EmergencyNumber(this.number, this.service);
  final String number;
  final EmergencyService service;

  String label({required bool ar}) => switch (service) {
        EmergencyService.ambulance => ar ? 'الإسعاف' : 'Ambulance',
        EmergencyService.fire => ar ? 'الدفاع المدني' : 'Civil Defense',
        EmergencyService.police => ar ? 'الشرطة' : 'Police',
        EmergencyService.unified => ar ? 'الطوارئ الموحد' : 'Unified emergency',
      };
}

/// Numbers for one country. [ambulance] is the number the emergency card
/// tells people to call.
class EmergencyNumbers {
  const EmergencyNumbers(this.country, this.numbers);

  /// ISO 3166-1 alpha-2 code, or null for the 112 fallback.
  final String? country;
  final List<EmergencyNumber> numbers;

  String get ambulance => numbers
      .firstWhere((n) => n.service == EmergencyService.ambulance,
          orElse: () => numbers.first)
      .number;
}

const saudiArabia = EmergencyNumbers('SA', [
  EmergencyNumber('997', EmergencyService.ambulance),
  EmergencyNumber('998', EmergencyService.fire),
  EmergencyNumber('999', EmergencyService.police),
  EmergencyNumber('911', EmergencyService.unified),
]);

// Syria: ambulance 110, fire 113, police 112.
// Source: CIA World Factbook, Syria travel facts ("Local Emergency Phone"),
// https://www.cia.gov/the-world-factbook/ , matching the Australian
// Smartraveller advice for Syria (call 110 for medical emergencies),
// https://www.smartraveller.gov.au/destinations/middle-east/syria
// Checked 2026-12-20.
const syria = EmergencyNumbers('SY', [
  EmergencyNumber('110', EmergencyService.ambulance),
  EmergencyNumber('113', EmergencyService.fire),
  EmergencyNumber('112', EmergencyService.police),
]);

/// Used when the country is unknown or not listed.
const fallbackNumbers = EmergencyNumbers(null, [
  EmergencyNumber('112', EmergencyService.unified),
]);

const knownEmergencyCountries = {'SA': saudiArabia, 'SY': syria};

EmergencyNumbers emergencyNumbersFor(String? country) =>
    knownEmergencyCountries[country?.toUpperCase()] ?? fallbackNumbers;

/// The device locale's country code; overridable in tests.
final deviceCountryProvider = Provider<String?>(
    (ref) => PlatformDispatcher.instance.locale.countryCode);

/// Manual country choice for emergency numbers. null follows the device.
/// The value 'OTHER' picks the 112 fallback.
class EmergencyCountryOverride extends AsyncNotifier<String?> {
  static const _key = 'emergencyCountry';

  @override
  Future<String?> build() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  Future<void> set(String? country) async {
    final prefs = await SharedPreferences.getInstance();
    if (country == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, country);
    }
    state = AsyncData(country);
  }
}

final emergencyCountryOverrideProvider =
    AsyncNotifierProvider<EmergencyCountryOverride, String?>(
        EmergencyCountryOverride.new);

/// Numbers for the chosen country, else the device country, else 112.
final emergencyNumbersProvider = Provider<EmergencyNumbers>((ref) {
  final chosen = ref.watch(emergencyCountryOverrideProvider).value;
  return emergencyNumbersFor(chosen ?? ref.watch(deviceCountryProvider));
});
