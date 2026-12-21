import 'package:flutter/widgets.dart';

import 'backup_crypto.dart';

/// Strings for backup, restore and delete-all (ar and en).
class BackupStrings {
  const BackupStrings._(this.ar);
  final bool ar;
  factory BackupStrings.of(BuildContext c) =>
      BackupStrings._(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get group => _t('Your data', 'بياناتك');
  String get backUpNow => _t('Back up now', 'نسخ احتياطي الآن');
  String get backUpHint =>
      _t('Encrypted file you keep', 'ملف مشفّر تحتفظ به');
  String get restore => _t('Restore from backup', 'استعادة من نسخة احتياطية');
  String get deleteAll => _t('Delete all my data', 'حذف كل بياناتي');

  // Passphrase
  String get passphrase => _t('Passphrase', 'كلمة المرور');
  String get confirmPassphrase =>
      _t('Repeat passphrase', 'أعد كتابة كلمة المرور');
  String get exportTitle => _t('Protect your backup', 'احمِ نسختك الاحتياطية');
  String get exportBody => _t(
      'Choose a passphrase. You need it to restore. If you lose it, nobody can open the file.',
      'اختر كلمة مرور. ستحتاجها للاستعادة. إن فقدتها فلن يستطيع أحد فتح الملف.');
  String get restoreTitle => _t('Restore from backup', 'استعادة من نسخة احتياطية');
  String get restoreBody => _t(
      'Enter the passphrase of this backup. Your current data will be replaced.',
      'أدخل كلمة مرور هذه النسخة. ستُستبدل بياناتك الحالية.');
  String get tooShort =>
      _t('Use at least 8 characters', 'استخدم 8 أحرف على الأقل');
  String get mismatch =>
      _t('Passphrases do not match', 'كلمتا المرور غير متطابقتين');
  String get cancel => _t('Cancel', 'إلغاء');
  String get create => _t('Create backup', 'إنشاء النسخة');
  String get restoreAction => _t('Restore', 'استعادة');

  // Progress and results
  String get working => _t('Working…', 'جارٍ العمل…');
  String get backupDone => _t('Backup created', 'تم إنشاء النسخة الاحتياطية');
  String get backupFailed =>
      _t('Could not create the backup', 'تعذر إنشاء النسخة الاحتياطية');
  String get restoreDone => _t('Backup restored', 'تمت الاستعادة');

  String error(BackupError e) => switch (e) {
        BackupError.wrongPassphrase =>
          _t('Wrong passphrase. Try again.', 'كلمة المرور غير صحيحة. حاول مرة أخرى.'),
        BackupError.notABackup =>
          _t('This is not a Muied backup file', 'هذا الملف ليس نسخة احتياطية من مُعِدّ'),
        BackupError.unsupportedVersion || BackupError.newerSchema => _t(
            'This backup is from a newer version. Update the app first.',
            'هذه النسخة من إصدار أحدث. حدّث التطبيق أولاً.'),
        BackupError.corrupted =>
          _t('The backup file is damaged', 'ملف النسخة الاحتياطية تالف'),
        BackupError.restoreFailed => _t(
            'Restore failed. Your data was not changed.',
            'فشلت الاستعادة. لم تتغير بياناتك.'),
      };

  // Delete all
  String get deleteTitle => _t('Delete all your data?', 'حذف كل بياناتك؟');
  String get deleteBody => _t(
      'This removes your profile, records, attachments, medicines, appointments, reminders and settings from this phone. It cannot be undone. Make a backup first if you may need them.',
      'سيحذف هذا ملفك الشخصي وسجلاتك ومرفقاتك وأدويتك ومواعيدك وتذكيراتك وإعداداتك من هذا الهاتف. لا يمكن التراجع. أنشئ نسخة احتياطية أولاً إن كنت قد تحتاجها.');
  String get confirmWord => _t('DELETE', 'حذف');
  String get typeToConfirm =>
      _t('Type DELETE to confirm', 'اكتب «حذف» للتأكيد');
  String get deleteAction => _t('Delete everything', 'حذف كل شيء');
  String get deleteFailed => _t(
      'Some data could not be deleted. Try again.',
      'تعذر حذف بعض البيانات. حاول مرة أخرى.');
}
