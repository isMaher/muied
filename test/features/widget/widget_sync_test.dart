import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/widget/widget_sync.dart';

void main() {
  test('widget taps open the matching screen', () {
    expect(routeForWidgetUri(Uri.parse('muied://sos')), '/more/sos');
    expect(routeForWidgetUri(Uri.parse('muied://reminders')), '/reminders');
    expect(routeForWidgetUri(Uri.parse('muied://other')), isNull);
  });

  test('notify does nothing before attach', () async {
    await WidgetSync.notify(DateTime(2026, 12, 20, 12));
  });
}
