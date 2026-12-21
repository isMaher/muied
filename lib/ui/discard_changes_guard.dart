import 'package:flutter/material.dart';

/// Wraps a form page so Back (system, gesture or `Navigator.maybePop`) asks
/// before dropping unsaved changes. [listenable] should fire when a field
/// changes; state kept with setState rebuilds the guard anyway.
class DiscardChangesGuard extends StatelessWidget {
  const DiscardChangesGuard({
    super.key,
    required this.isDirty,
    required this.listenable,
    required this.child,
  });

  final bool Function() isDirty;
  final Listenable listenable;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: listenable,
        child: child,
        builder: (context, child) => PopScope<Object?>(
          canPop: !isDirty(),
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            final discard = await confirmDiscardChanges(context);
            if (discard && context.mounted) Navigator.of(context).pop(result);
          },
          child: child!,
        ),
      );
}

/// Asks "Discard changes?". True when the user chooses Discard.
Future<bool> confirmDiscardChanges(BuildContext context) async {
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  String t(String en, String arText) => ar ? arText : en;
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(t('Discard changes?', 'تجاهل التغييرات؟')),
      content: Text(t('What you entered will not be saved.',
          'لن يُحفظ ما أدخلته.')),
      actions: [
        TextButton(
          key: const ValueKey('discard-keep'),
          onPressed: () => Navigator.of(c).pop(false),
          child: Text(t('Keep editing', 'متابعة التعديل')),
        ),
        TextButton(
          key: const ValueKey('discard-confirm'),
          onPressed: () => Navigator.of(c).pop(true),
          child: Text(t('Discard', 'تجاهل')),
        ),
      ],
    ),
  );
  return yes ?? false;
}
