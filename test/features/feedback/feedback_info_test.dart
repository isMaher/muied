import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/feedback/feedback_info.dart';

void main() {
  const info = FeedbackInfo(
    appVersion: '1.0.0',
    os: 'Android',
    osVersion: '15 (SDK 35)',
    device: 'Google Pixel 8',
    locale: 'ar',
  );

  test('details list version, OS, device and language only', () {
    expect(
      info.details,
      'App version: 1.0.0\n'
      'OS: Android 15 (SDK 35)\n'
      'Device: Google Pixel 8\n'
      'Language: ar',
    );
  });

  test('mailto is prefilled and encoded with %20, not +', () {
    final uri = info.mailto('team@example.com', 'Hi & bye');
    final s = uri.toString();
    expect(s, startsWith('mailto:team@example.com?subject=Muied%20feedback'));
    expect(s, isNot(contains('+')));
    expect(s, contains('Hi%20%26%20bye'));
    expect(Uri.decodeComponent(s), contains('Device: Google Pixel 8'));
  });

  test('GitHub issue URL goes to the repo with title and body', () {
    final uri = info.githubIssue('اكتب رسالتك هنا:');
    expect(
      uri.toString(),
      startsWith('https://github.com/isMaher/muied/issues/new?title='),
    );
    expect(uri.queryParameters['title'], 'Muied feedback (1.0.0)');
    expect(uri.queryParameters['body'], contains('اكتب رسالتك هنا:'));
    expect(uri.queryParameters['body'], contains('OS: Android 15 (SDK 35)'));
  });

  test('email address is left for the owner to fill', () {
    expect(feedbackEmail, isEmpty);
  });
}
