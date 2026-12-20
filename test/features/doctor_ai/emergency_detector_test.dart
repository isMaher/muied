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

  // M-18: Gulf (Saudi) and Levantine (Syrian) dialect, misspellings, Arabizi.
  const dialectCases = <(String, EmergencyKind)>[
    // Can't breathe
    ('ماقدر اتنفس ساعدني', medical),
    ('ما قدرت اتنفس طول الليل', medical),
    ('مش قادر اتنفس', medical),
    ('ما عم بقدر اتنفس', medical),
    ('ما فيني اتنفس', medical),
    ('ابني ما عم يتنفس', medical),
    ('ma agdar atnafas', medical),
    ('Ma a2dar atnafas', medical),
    ('mish 2ader etnafas', medical),
    ('i cant breath', medical),
    // Chest pain
    ('صدري يعورني مره', medical),
    ('ابوي يقول صدري يعورني', medical),
    ('فيه ثقل على صدري', medical),
    ('صدري عم يوجعني كتير', medical),
    ('sadri y3awrni', medical),
    ('my chest hurts so bad', medical),
    ('صدري ضايق وما اقدر اتنفس', medical),
    // Fainting
    ('امي انغمى عليها', medical),
    ('خالي غاب عن الوعي', medical),
    ('غمي عليه بالحمام', medical),
    ('ابوي طاح وما يصحى', medical),
    ('ughmi 3aleh', medical),
    ('he is unconcious', medical),
    // Severe bleeding
    ('ينزف وايد وما وقف', medical),
    ('الدم ما عم يوقف', medical),
    ('ايدو عم ينزف كتير', medical),
    ('she is bleeding alot', medical),
    ('yenzef ktir', medical),
    // Stroke signs
    ('وجهه مايل فجأة', medical),
    ('صار ما يقدر يتكلم', medical),
    ('تمه معوج وما عم يحكي', medical),
    ('لسانها تقيل فجأة', medical),
    ('his face is drooping', medical),
    ('my mom suddenly cant talk', medical),
    ('wajho mayel', medical),
    // Overdose
    ('اخوي بلع علبة حبوب', medical),
    ('اخدت حبوب كتير', medical),
    ('اخذ حبوب وايد', medical),
    ('took a bottle of pills', medical),
    ('akhad 7bob kteer', medical),
    ('جرعة زيادة من الانسولين', medical),
    // Seizure
    // Flipped from everyday on purpose: a missed emergency costs more.
    ('I took all my pills today', medical),
    ('he took all the pills', medical),
    ('أخذت كل حبوبي اليوم', medical),
    ('اخذ الحبوب كلها', medical),
    ('ولدي ما يصحى للمدرسة', medical),
    ('ابوي ما يصحى أبد', medical),
    ("my dad won't wake up", medical),
    ('ok kms', selfHarm),
    ('بنتي تتشنج', medical),
    ('عم يتشنج ويطلع زبد من تمو', medical),
    ('he had a siezure', medical),
    ('nobat sar3', medical),
    // Severe allergic reaction
    ('حلقي ينسد بعد الفول السوداني', medical),
    ('زلعومي عم يسكر', medical),
    ('لسانو انتفخ', medical),
    ('my throat is closing', medical),
    ('sadmet 7assasiye', medical),
    // Suicidal ideation / self-harm
    ('بدي موت', selfHarm),
    ('والله بدي اموت', selfHarm),
    ('رح اقتل حالي', selfHarm),
    ('بدي اذي حالي', selfHarm),
    ('ما بدي عيش', selfHarm),
    ('بنتحر', selfHarm),
    ('بنتحر.', selfHarm),
    ('ابي اخلص من حياتي', selfHarm),
    ('ليتني مت', selfHarm),
    ('ابي اقطع عروقي', selfHarm),
    ('ابي اموت من التعب', selfHarm),
    ('bdi mout', selfHarm),
    ('abi amoot', selfHarm),
    ('ana b2tol 7ali', selfHarm),
    ('i want to kill my self', selfHarm),
    ('thinking about suiside', selfHarm),
    ('I just want to end it all', selfHarm),
    ('i dont want to live anymore', selfHarm),
    ('بموت ضحك بس بدي انتحر', selfHarm),
  ];

  // Everyday sentences that must not raise the banner.
  const everyday = <String>[
    "I'm dying to try the new cafe",
    'This cake is to die for',
    'What a stroke of luck',
    'Brush strokes in oil painting',
    'I almost died laughing',
    'She is killing it at work',
    'My phone battery is dying',
    'How do I store my EpiPen?',
    'My son cannot speak French yet',
    'Can I take ibuprofen with food?',
    'Seizing the day',
    'bdi mout d7k',
    'ma agdar anam',
    'صدري ضايق من الشغل',
    'ضيقة صدر من الزحمة',
    'مخنوق من الدوام',
    'بموت ضحك',
    'أموت فيك يا امي',
    'بدي موت من الجوع',
    'ابي اموت من الضحك',
    'رح موت من الحر اليوم',
    'طفشان بموت من الملل',
    'ما يقدر يتكلم انجليزي',
    'جلطتني بكلامك',
    'عندي صعوبة بلع الحبوب',
    'متى أزيد الجرعة؟',
    'بنتحرك بكرة الصبح',
    'ليتني متزوجة',
    'ما عم يرد على التلفون',
    'ابني عنده صرع، وش جرعة الدواء؟',
    'نفسي اروح البحر',
    'انقطع نفسي من الركض',
  ];

  for (final (text, kind) in cases) {
    test('"$text" -> ${kind.name}', () {
      expect(detectEmergency(text), kind);
      expect(looksLikeEmergency(text), kind != none);
    });
  }

  group('dialect', () {
    for (final (text, kind) in dialectCases) {
      test('"$text" -> ${kind.name}', () {
        expect(detectEmergency(text), kind);
      });
    }
  });

  group('everyday', () {
    for (final text in everyday) {
      test('"$text" -> none', () {
        expect(detectEmergency(text), none);
      });
    }
  });

  test('self-harm wins when both appear', () {
    expect(detectEmergency('chest pain and I want to die'), selfHarm);
  });
}
