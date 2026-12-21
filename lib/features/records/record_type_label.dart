import '../../core/models/enums.dart';
import '../../l10n/l10n.dart';

extension RecordTypeLabel on AppLocalizations {
  String recordType(RecordType t) => switch (t) {
    RecordType.visit => recordTypeVisit,
    RecordType.lab => recordTypeLab,
    RecordType.prescription => recordTypePrescription,
    RecordType.imaging => recordTypeImaging,
    RecordType.vaccine => recordTypeVaccine,
    RecordType.other => recordTypeOther,
  };
}
