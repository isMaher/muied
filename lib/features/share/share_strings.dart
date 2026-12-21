import 'package:flutter/widgets.dart';

import '../../core/models/enums.dart';

/// Strings for the share page and the PDF. [ShareStrings.forLanguage] is used
/// by the PDF builder, which has no BuildContext.
class ShareStrings {
  const ShareStrings(this.ar);
  final bool ar;
  factory ShareStrings.of(BuildContext c) =>
      ShareStrings(Localizations.localeOf(c).languageCode == 'ar');
  factory ShareStrings.forLanguage(String code) => ShareStrings(code == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get title => _t('Share with a doctor', 'مشاركة مع الطبيب');
  String get intro => _t('Choose the records to include. The PDF also has your profile and current medicines.',
      'اختر السجلات التي تريد تضمينها. يحتوي الملف أيضاً على ملفك الشخصي وأدويتك الحالية.');
  String get selectAll => _t('Select all', 'تحديد الكل');
  String get selectNone => _t('Select none', 'إلغاء التحديد');
  String get noRecords => _t('No records to share yet', 'لا توجد سجلات للمشاركة بعد');
  String get share => _t('Create PDF', 'إنشاء PDF');
  String get previewTitle => _t('In the PDF', 'ما سيتضمنه الملف');
  String get alwaysIncluded => _t('Always included', 'يُضاف دائماً');
  String get profileRow => _t('Your profile', 'ملفك الشخصي');
  String get profileRowHint => _t('Name, age, blood type, allergies, conditions, emergency contact',
      'الاسم والعمر وفصيلة الدم والحساسية والأمراض وجهة الاتصال للطوارئ');
  String get medicinesRow => _t('Current medicines', 'الأدوية الحالية');
  String medicinesCount(int n) => _t(n == 0 ? 'None active' : '$n active', n == 0 ? 'لا توجد أدوية فعّالة' : '$n فعّالة');
  String get recordsSection => _t('Records', 'السجلات');
  String selectedCount(int a, int b) => _t('$a of $b selected', 'تم تحديد $a من $b');
  String get optional => _t('Optional', 'اختياري');
  String get includePhotos => _t('Include photos', 'تضمين الصور');
  String get includePhotosHint => _t('Photos attached to the selected records. PDF files are listed by name.',
      'الصور المرفقة بالسجلات المحددة. ملفات PDF تُذكر بأسمائها.');
  String get includeAdherence =>
      _t('Include medicine adherence (last 30 days)', 'تضمين الالتزام بالأدوية (آخر 30 يوماً)');
  String get includeAdherenceHint => _t('Doses taken out of doses due, per medicine',
      'الجرعات المأخوذة من الجرعات المستحقة لكل دواء');
  String get failed => _t('Could not create the PDF', 'تعذر إنشاء ملف PDF');

  // PDF content
  String get pdfTitle => _t('Medical summary', 'ملخص طبي');
  String get patient => _t('Patient', 'المريض');
  String get name => _t('Name', 'الاسم');
  String get birthDate => _t('Birth date', 'تاريخ الميلاد');
  String get sex => _t('Sex', 'الجنس');
  String get bloodType => _t('Blood type', 'فصيلة الدم');
  String get height => _t('Height (cm)', 'الطول (سم)');
  String get weight => _t('Weight (kg)', 'الوزن (كجم)');
  String get allergies => _t('Allergies', 'الحساسية');
  String get conditions => _t('Chronic conditions', 'الأمراض المزمنة');
  String get contact => _t('Emergency contact', 'جهة الاتصال للطوارئ');
  String get medicines => _t('Current medicines', 'الأدوية الحالية');
  String get records => _t('Records', 'السجلات');
  String get none => _t('None', 'لا يوجد');
  String get hospital => _t('Hospital', 'المستشفى');
  String get doctor => _t('Doctor', 'الطبيب');
  String get notes => _t('Notes', 'ملاحظات');
  String get times => _t('Times', 'الأوقات');
  String get attachedFiles => _t('Attached files', 'ملفات مرفقة');
  String adherenceTitle(int days) =>
      _t('Medicine adherence (last $days days)', 'الالتزام بالأدوية (آخر $days يوماً)');
  String get medicine => _t('Medicine', 'الدواء');
  String get takenOfDue => _t('Taken / due', 'المأخوذة / المستحقة');
  String get percent => _t('%', 'النسبة');
  String get noDosesDue => _t('No doses were due in this period', 'لم تكن هناك جرعات مستحقة في هذه الفترة');
  String get scanForApp => _t('Muied app', 'تطبيق مُعِدّ');
  String get generated => _t('Created with Muied', 'أُنشئ بواسطة مُعِدّ');
  String createdOn(String date) => _t('Created on $date', 'تاريخ الإنشاء: $date');
  String get enteredByPatient => _t(
      'Entered by the patient. Not reviewed by a clinician.',
      'أدخل المريض هذه البيانات، ولم يراجعها طبيب.');

  String sexLabel(Sex s) => switch (s) {
        Sex.male => _t('Male', 'ذكر'),
        Sex.female => _t('Female', 'أنثى'),
        Sex.unspecified => '',
      };

  String recordType(RecordType t) => switch (t) {
        RecordType.visit => _t('Visit', 'زيارة'),
        RecordType.lab => _t('Lab', 'تحليل'),
        RecordType.prescription => _t('Prescription', 'وصفة'),
        RecordType.imaging => _t('Imaging', 'أشعة'),
        RecordType.vaccine => _t('Vaccine', 'تطعيم'),
        RecordType.other => _t('Other', 'أخرى'),
      };
}
