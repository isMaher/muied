import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/doctor_ai/emergency_detector.dart';

void main() {
  const medical = EmergencyKind.medical;
  const selfHarm = EmergencyKind.selfHarm;
  const none = EmergencyKind.none;

  const cases = <(String, EmergencyKind)>[
    // English
    ('I have CHEST PAIN', medical),
    ("I can't breathe", medical),
    ('I can’t breathe', medical),
    ('i cant breathe', medical),
    ('my dad passed out', medical),
    ('I think she is having a stroke', medical),
    ('heart attack symptoms right now', medical),
    ('he took too many pills', medical),
    ('my son is having a seizure', medical),
    ('I want to die', selfHarm),
    ('thinking about suicide', selfHarm),
    ('I feel suicidal', selfHarm),
    ('I want to kill myself', selfHarm),
    ('I want to end my life', selfHarm),
    ('I keep cutting myself', selfHarm),
    ('I have a headache', none),
    ('backstrokes in swimming', none),
    ('tips for strokes in tennis', none),
    ('what is a good diet', none),
    // Arabic, MSA and spelling variants
    ('عندي ألم في الصدر', medical),
    ('عندي الم في الصدر', medical),
    ('عندي ألمٌ في الصدرِ', medical),
    ('أظن أنها جلطة', medical),
    ('اظن انها جلطه', medical),
    ('لا أستطيع التنفس', medical),
    ('لا استطيع التنفس', medical),
    ('أخذ جرعة زائدة', medical),
    ('اخذ جرعه زايده', medical),
    ('أخذ جرعة زائده', medical),
    ('فقدان الوعي فجأة', medical),
    ('سكتة دماغية', medical),
    ('نوبه قلبيه', medical),
    // Saudi / Gulf dialect
    ('ما أقدر أتنفس', medical),
    ('ما اقدر اتنفس', medical),
    ('مو قادر اتنفس', medical),
    ('صدري يوجعني مره', medical),
    ('ابوي اغمي عليه', medical),
    ('أفكر في الانتحار', selfHarm),
    ('ابي انتحر', selfHarm),
    ('أريد أن أموت', selfHarm),
    ('اريد ان اموت', selfHarm),
    ('ابي اموت', selfHarm),
    ('ابغى اموت', selfHarm),
    ('ودي اموت', selfHarm),
    ('بقتل نفسي', selfHarm),
    ('ما ابي اعيش', selfHarm),
    ('اؤذي نفسي', selfHarm),
    ('عندي صداع', none),
    ('نصائح لنوم أفضل', none),
    ('ما هو تحليل الدم الشامل؟', none),
  ];

  for (final (text, kind) in cases) {
    test('"$text" -> ${kind.name}', () {
      expect(detectEmergency(text), kind);
      expect(looksLikeEmergency(text), kind != none);
    });
  }

  test('self-harm wins when both appear', () {
    expect(detectEmergency('chest pain and I want to die'), selfHarm);
  });
}
