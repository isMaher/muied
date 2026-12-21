import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/models/enums.dart';

/// Records-feature strings (en/ar). To be moved into ARB files later.
class RecordsStrings {
  const RecordsStrings._(this.isAr, this.localeName);

  factory RecordsStrings.of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return RecordsStrings._(code == 'ar', code);
  }

  final bool isAr;
  final String localeName;

  String _t(String en, String ar) => isAr ? ar : en;

  String get title => _t('Records', 'السجلات');
  String get searchHint => _t('Search records', 'ابحث في السجلات');
  String get all => _t('All', 'الكل');
  String get emptyTitle => _t('No records yet', 'لا توجد سجلات بعد');
  String get emptyBody => _t(
      'Keep your visits, lab results, prescriptions and scans in one place.',
      'احفظ زياراتك ونتائج التحاليل والوصفات والأشعة في مكان واحد.');
  String get add => _t('Add record', 'إضافة سجل');
  String get noMatches => _t('No matching records', 'لا توجد نتائج مطابقة');
  String get newRecord => _t('New record', 'سجل جديد');
  String get editRecord => _t('Edit record', 'تعديل السجل');
  String get recordTitle => _t('Record name', 'اسم السجل');
  String get specialty => _t('Specialty', 'التخصص');
  String get moreDetails => _t('More details', 'تفاصيل أكثر');
  String get complaint => _t('Complaint', 'الشكوى');
  String get investigations => _t('Investigations', 'الفحوصات');
  String get diagnosis => _t('Diagnosis', 'التشخيص');
  String get medication => _t('Medication', 'الأدوية');
  String get remind => _t('Remind', 'ذكّرني');
  String get type => _t('Type', 'النوع');
  String get date => _t('Date', 'التاريخ');
  String get hospital => _t('Hospital', 'المستشفى');
  String get doctor => _t('Doctor name', 'اسم الطبيب');
  String get notes => _t('Notes', 'ملاحظات');
  String get requiredField => _t('Required', 'مطلوب');
  String get save => _t('Save', 'حفظ');
  String get edit => _t('Edit', 'تعديل');
  String get delete => _t('Delete', 'حذف');
  String get cancel => _t('Cancel', 'إلغاء');
  String get deleteTitle => _t('Delete this record?', 'حذف هذا السجل؟');
  String get deleteBody => _t(
      'The record and its attached files will be removed from this phone.',
      'سيتم حذف السجل ومرفقاته من هذا الهاتف.');
  String get attachments => _t('Attachments', 'المرفقات');
  String get noAttachments => _t('No attachments', 'لا توجد مرفقات');
  String get addFile => _t('Add file', 'إضافة ملف');
  String get takePhoto => _t('Take photo', 'التقاط صورة');
  String get remove => _t('Remove', 'إزالة');
  String get close => _t('Close', 'إغلاق');
  String get notFound => _t('Record not found', 'السجل غير موجود');
  String get more => _t('More', 'المزيد');
  String get noMatchesBody => _t(
      'Try another word, or clear the filter.', 'جرّب كلمة أخرى أو أزل التصفية.');
  String get clearSearch => _t('Clear search', 'مسح البحث');
  String get clearFilters => _t('Clear filters', 'إزالة التصفية');
  String get detailsSection => _t('Details', 'التفاصيل');
  String get imageUnavailable =>
      _t('Image unavailable', 'الصورة غير متاحة');
  String get fileUnavailable =>
      _t('This file could not be opened.', 'تعذّر فتح هذا الملف.');
  String get loadError => _t('Your records could not be loaded. Try again.',
      'تعذّر تحميل السجلات. حاول مرة أخرى.');
  String get saveError => _t('The record was not saved. Try again.',
      'لم يُحفظ السجل. حاول مرة أخرى.');
  String get retry => _t('Try again', 'حاول مرة أخرى');

  String typeLabel(RecordType t) => switch (t) {
        RecordType.visit => _t('Visit', 'زيارة'),
        RecordType.lab => _t('Lab', 'تحليل'),
        RecordType.prescription => _t('Prescription', 'وصفة'),
        RecordType.imaging => _t('Imaging', 'أشعة'),
        RecordType.vaccine => _t('Vaccine', 'تطعيم'),
        RecordType.other => _t('Other', 'أخرى'),
      };

  String formatShort(DateTime d) {
    try {
      return DateFormat.MMMd(localeName).format(d);
    } catch (_) {
      return DateFormat.MMMd('en').format(d);
    }
  }

  String formatMonth(DateTime d) {
    try {
      return DateFormat.yMMMM(localeName).format(d);
    } catch (_) {
      return DateFormat.yMMMM('en').format(d);
    }
  }

  String formatDate(DateTime d) {
    try {
      return DateFormat.yMMMd(localeName).format(d);
    } catch (_) {
      return DateFormat.yMMMd('en').format(d);
    }
  }
}
