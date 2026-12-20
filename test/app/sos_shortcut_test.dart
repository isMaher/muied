import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/sos/sos_page.dart';

import '../helpers/test_app.dart';

/// The data URI of the Android "SOS" launcher shortcut.
String shortcutData() {
  final xml = File('android/app/src/main/res/xml/shortcuts.xml')
      .readAsStringSync();
  return RegExp(r'android:data="([^"]+)"').firstMatch(xml)!.group(1)!;
}

Future<void> deepLink(WidgetTester tester, String location) async {
  final message = const JSONMethodCodec().encodeMethodCall(
    MethodCall('pushRouteInformation', {'location': location, 'state': null}),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    message,
    (_) {},
  );
  await tester.pumpAndSettle();
}

void main() {
  test('the SOS shortcut points at the SOS route', () {
    expect(Uri.parse(shortcutData()).path, '/more/sos');
  });

  testMouid('the SOS shortcut link opens the SOS page', (tester) async {
    await pumpMouid(tester, locale: 'en');
    expect(find.byType(SosPage), findsNothing);
    await deepLink(tester, shortcutData());
    expect(find.byType(SosPage), findsOneWidget);
  });
}
