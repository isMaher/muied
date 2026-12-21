import 'package:flutter/widgets.dart';

import '../../core/models/enums.dart';
import '../../core/text/ar_plural.dart';

/// Strings for the reminders feature (en + ar).
class RemindersStrings {
  const RemindersStrings._(this._ar);

  final bool _ar;

  static const _en = RemindersStrings._(false);
  static const _arabic = RemindersStrings._(true);

  static RemindersStrings of(BuildContext context) =>
      byCode(Localizations.localeOf(context).languageCode);

  static RemindersStrings byCode(String code) => code == 'ar' ? _arabic : _en;

  String _t(String en, String ar) => _ar ? ar : en;

  String get title => _t('Reminders', 'التذكيرات');
  String get medicines => _t('Medicines', 'الأدوية');
  String get appointments => _t('Appointments', 'المواعيد');
  String get todayDoses => _t('Today', 'اليوم');
  String get noDosesToday =>
      _t('No doses scheduled today.', 'لا توجد جرعات اليوم.');
  String get taken => _t('Taken', 'تم أخذها');
  String get takenDone => _t('Taken', 'تم');
  String get skip => _t('Skip', 'تخطي');
  String get skipped => _t('Skipped', 'تم التخطي');
  String get undo => _t('Undo', 'تراجع');
  String get doseTakenSnack => _t('Dose marked as taken', 'سُجّلت الجرعة');
  String get doseSkippedSnack => _t('Dose skipped', 'تم تخطي الجرعة');
  String get addMedicine => _t('Medicine reminder', 'تذكير بدواء');
  String get addAppointment => _t('Appointment', 'موعد');
  String get addMedicineHint =>
      _t('Doses on a schedule or as needed', 'جرعات بجدول أو عند الحاجة');
  String get addAppointmentHint =>
      _t(
        'A doctor visit with a reminder before it',
        'زيارة طبيب مع تذكير قبلها',
      );
  String get today => _t('Today', 'اليوم');
  String get missed => _t('Missed', 'فائتة');
  String get later => _t('Later', 'لاحقاً');
  String get upcomingAppointments =>
      _t('Upcoming appointments', 'المواعيد القادمة');
  String get myMedicines => _t('Medicines', 'الأدوية');
  String get formLabel => _t('Form', 'الشكل');
  String get formHint => _t('Pill, syrup, injection', 'حبوب، شراب، حقنة');
  String get appointmentTitle => _t('Title', 'العنوان');
  String get inactive => _t('Paused', 'متوقف');
  String get noAppointmentsUpcoming =>
      _t('No appointments coming up.', 'لا توجد مواعيد قادمة.');
  String get noMedicinesSchedule =>
      _t('No medicines scheduled.', 'لا توجد أدوية مجدولة.');
  String get noMedicines => _t('No medicines yet.', 'لا توجد أدوية بعد.');
  String get noAppointments =>
      _t('No appointments yet.', 'لا توجد مواعيد بعد.');
  String get editMedicine => _t('Edit medicine', 'تعديل الدواء');
  String get newMedicine => _t('New medicine', 'دواء جديد');
  String get editAppointment => _t('Edit appointment', 'تعديل الموعد');
  String get newAppointment => _t('New appointment', 'موعد جديد');
  String get name => _t('Name', 'الاسم');
  String get dose => _t('Dose', 'الجرعة');
  String get form => _t('Form (pill, syrup...)', 'الشكل (حبوب، شراب...)');
  String get notes => _t('Notes', 'ملاحظات');
  String get newReminder => _t('Add reminder', 'إضافة تذكير');
  String get chooseType => _t('What do you want to add?', 'ماذا تريد أن تضيف؟');
  String get all => _t('All', 'الكل');
  String get noReminders => _t('No reminders yet.', 'لا توجد تذكيرات بعد.');
  String get frequency => _t('Times of day', 'أوقات الجرعات');
  String get remarks => _t('Notes', 'ملاحظات');
  String get pastAppointment => _t('Past', 'انتهى');
  String fromRecord(String title) =>
      _ar ? 'من السجل: $title' : 'From record: $title';
  String get times => _t('Times of day', 'أوقات الجرعات');
  String get addTime => _t('Add time', 'إضافة وقت');
  String get startDate => _t('Start date', 'تاريخ البدء');
  String get endDate => _t('End date (optional)', 'تاريخ الانتهاء (اختياري)');
  String get clear => _t('Clear', 'مسح');
  String get active => _t('Active', 'مفعّل');
  String get save => _t('Save', 'حفظ');
  String get delete => _t('Delete', 'حذف');
  String get cancel => _t('Cancel', 'إلغاء');
  String get deleteConfirm =>
      _t('Delete this item?', 'هل تريد حذف هذا العنصر؟');
  String get required => _t('Required', 'مطلوب');
  String get addOneTime =>
      _t('Add at least one time', 'أضف وقتاً واحداً على الأقل');
  String get endBeforeStart =>
      _t('End date is before start date', 'تاريخ الانتهاء قبل تاريخ البدء');
  String get pickDate => _t('Select date', 'اختر التاريخ');
  String get pickTime => _t('Select time', 'اختر الوقت');
  String get dateTime => _t('Date and time', 'التاريخ والوقت');
  String get chooseDateTime =>
      _t('Select date and time', 'اختر التاريخ والوقت');
  String get mustBeFuture => _t(
    'Pick a date and time in the future',
    'اختر تاريخاً ووقتاً في المستقبل',
  );
  String get hospital => _t('Hospital', 'المستشفى');
  String get doctor => _t('Doctor', 'الطبيب');
  String get remindBefore => _t('Remind me before', 'ذكّرني قبل');
  String get dayBeforeNote => _t(
    'A reminder is also sent one day before.',
    'يصلك تذكير آخر قبل الموعد بيوم.',
  );
  String remindOption(int minutes) {
    if (minutes % 1440 == 0) {
      final d = minutes ~/ 1440;
      return _ar
          ? arPlural(
              d,
              one: 'قبل يوم',
              two: 'قبل يومين',
              few: 'قبل $d أيام',
              many: 'قبل $d يوماً',
              other: 'قبل $d يوم',
            )
          : '$d day${d == 1 ? '' : 's'}';
    }
    if (minutes % 60 == 0) {
      final h = minutes ~/ 60;
      return _ar
          ? arPlural(
              h,
              one: 'قبل ساعة',
              two: 'قبل ساعتين',
              few: 'قبل $h ساعات',
              many: 'قبل $h ساعة',
              other: 'قبل $h ساعة',
            )
          : '$h hour${h == 1 ? '' : 's'}';
    }
    return _ar
        ? arPlural(
            minutes,
            one: 'قبل دقيقة',
            two: 'قبل دقيقتين',
            few: 'قبل $minutes دقائق',
            many: 'قبل $minutes دقيقة',
            other: 'قبل $minutes دقيقة',
          )
        : '$minutes minute${minutes == 1 ? '' : 's'}';
  }

  // Schedule types (medicine form and list).
  String get repeats => _t('Repeats', 'التكرار');
  String scheduleType(ScheduleType t) => switch (t) {
    ScheduleType.daily => _t('Every day', 'كل يوم'),
    ScheduleType.everyNDays => _t('Every few days', 'كل عدة أيام'),
    ScheduleType.weekdays => _t('Specific days', 'أيام محددة'),
    ScheduleType.everyNHours => _t('Every few hours', 'كل عدة ساعات'),
    ScheduleType.asNeeded => _t('As needed', 'عند الحاجة'),
  };
  String everyNDays(int n) => _ar
      ? arPlural(
          n,
          one: 'كل يوم',
          two: 'كل يومين',
          few: 'كل $n أيام',
          many: 'كل $n يوماً',
          other: 'كل $n يوم',
        )
      : (n == 1 ? 'Every day' : 'Every $n days');
  String everyNHours(int n) => _ar
      ? arPlural(
          n,
          one: 'كل ساعة',
          two: 'كل ساعتين',
          few: 'كل $n ساعات',
          many: 'كل $n ساعة',
          other: 'كل $n ساعة',
        )
      : (n == 1 ? 'Every hour' : 'Every $n hours');
  String get days => _t('Days', 'الأيام');
  String get pickOneDay =>
      _t('Pick at least one day', 'اختر يوماً واحداً على الأقل');
  String get fromTime => _t('From', 'من');
  String get untilTime => _t('Until', 'حتى');
  String get untilBeforeFrom =>
      _t('End time is before start time', 'وقت الانتهاء قبل وقت البدء');
  String get asNeededHint => _t(
    'No alarm. Log each dose from Reminders when you take it.',
    'بدون تنبيه. سجّل كل جرعة من صفحة التذكيرات عند أخذها.',
  );
  String get logDose => _t('Log dose', 'تسجيل جرعة');
  String get doseLoggedSnack => _t('Dose logged', 'سُجّلت الجرعة');

  // Unsaved changes.
  String get discardTitle => _t('Discard changes?', 'تجاهل التغييرات؟');
  String get discardBody =>
      _t('Your changes will be lost.', 'ستفقد التغييرات التي أجريتها.');
  String get discard => _t('Discard', 'تجاهل');
  String get keepEditing => _t('Keep editing', 'متابعة التعديل');

  String get notifDoseTitle => _t('Time for your medicine', 'حان وقت دوائك');
  String notifDoseBody(String name, String dose) =>
      dose.isEmpty ? name : '$name - $dose';
  String get notifFollowUpTitle =>
      _t('Did you take your medicine?', 'هل أخذت دواءك؟');
  String get snooze => _t('Snooze 10 min', 'ذكّرني بعد 10 دقائق');
  String get notifAppointmentTitle => _t('Upcoming appointment', 'موعد قادم');

  /// Bodies used while the app lock is on: no medicine or appointment name
  /// on the lock screen.
  String get notifDoseBodyPrivate =>
      _t('Open Muied to see which one', 'افتح مُعِدّ لمعرفة الدواء');
  String get notifAppointmentBodyPrivate =>
      _t('Open Muied for the details', 'افتح مُعِدّ لمعرفة التفاصيل');
  String get channelDoses => _t('Medicine reminders', 'تذكيرات الأدوية');
  String get channelAppointments =>
      _t('Appointment reminders', 'تذكيرات المواعيد');
  String get permissionDenied => _t(
    'Notifications are off, so reminders will not ring. Enable them in system settings.',
    'الإشعارات متوقفة فلن تصلك التذكيرات. فعّلها من إعدادات النظام.',
  );
}
