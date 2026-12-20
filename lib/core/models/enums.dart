enum RecordType { visit, lab, prescription, imaging, vaccine, other }

enum BloodType {
  aPos,
  aNeg,
  bPos,
  bNeg,
  abPos,
  abNeg,
  oPos,
  oNeg,
  unknown;

  String get label => switch (this) {
        aPos => 'A+',
        aNeg => 'A-',
        bPos => 'B+',
        bNeg => 'B-',
        abPos => 'AB+',
        abNeg => 'AB-',
        oPos => 'O+',
        oNeg => 'O-',
        unknown => '?',
      };
}

enum Sex { male, female, unspecified }
