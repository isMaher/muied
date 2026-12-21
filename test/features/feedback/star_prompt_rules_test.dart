import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/feedback/star_prompt.dart';

void main() {
  const rules = StarPromptRules();
  final t0 = DateTime(2026, 12, 1, 9);

  StarPromptState takeDoses(StarPromptState s, int n, DateTime now) {
    for (var i = 0; i < n; i++) {
      s = rules.onMoment(s, StarMoment.doseTaken, now, scheduled: now);
    }
    return s;
  }

  test('not before the 7th dose, yes on the 7th', () {
    var s = takeDoses(const StarPromptState(), 6, t0);
    expect(rules.shouldShow(s, StarMoment.doseTaken, t0), isFalse);
    s = takeDoses(s, 1, t0);
    expect(s.dosesTaken, 7);
    expect(rules.shouldShow(s, StarMoment.doseTaken, t0), isTrue);
  });

  test('3rd PDF share triggers it', () {
    var s = const StarPromptState();
    for (var i = 0; i < 2; i++) {
      s = rules.onMoment(s, StarMoment.pdfShared, t0);
      expect(rules.shouldShow(s, StarMoment.pdfShared, t0), isFalse);
    }
    s = rules.onMoment(s, StarMoment.pdfShared, t0);
    expect(rules.shouldShow(s, StarMoment.pdfShared, t0), isTrue);
  });

  test('only the moment that just happened can trigger it', () {
    final s = takeDoses(const StarPromptState(), 7, t0);
    expect(rules.shouldShow(s, StarMoment.pdfShared, t0), isFalse);
  });

  test('never twice', () {
    final s = takeDoses(const StarPromptState(), 20, t0).copyWith(shown: true);
    expect(rules.shouldShow(s, StarMoment.doseTaken, t0), isFalse);
  });

  test('no prompt within 24 h of SOS, emergency or a skipped dose', () {
    var s = takeDoses(const StarPromptState(), 6, t0);
    s = rules.onQuiet(s, t0);
    final soon = t0.add(const Duration(hours: 23));
    s = takeDoses(s, 1, soon);
    expect(rules.shouldShow(s, StarMoment.doseTaken, soon), isFalse);
    final later = t0.add(const Duration(hours: 25));
    s = takeDoses(s, 1, later);
    expect(rules.shouldShow(s, StarMoment.doseTaken, later), isTrue);
  });

  test('a dose taken over an hour late counts as missed', () {
    var s = takeDoses(const StarPromptState(), 6, t0);
    final late = t0.add(const Duration(hours: 3));
    s = rules.onMoment(s, StarMoment.doseTaken, late, scheduled: t0);
    expect(s.dosesTaken, 6);
    expect(s.quietSince, late);
    expect(rules.shouldShow(s, StarMoment.doseTaken, late), isFalse);
  });
}
