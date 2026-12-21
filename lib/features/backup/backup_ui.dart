import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../more/more_kit.dart';
import 'backup_crypto.dart';
import 'backup_providers.dart';

const minPassphraseLength = 8;

/// "Your data" group for the More page: back up, restore, delete all.
class BackupGroup extends ConsumerWidget {
  const BackupGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    return KitGroup(
      title: s.backupGroup,
      children: [
        KitRow(
          key: const Key('backupNow'),
          icon: Icons.cloud_upload_outlined,
          title: s.backupBackUpNow,
          subtitle: s.backupBackUpHint,
          trailing: const KitChevron(),
          onTap: () => runBackup(context, ref),
        ),
        KitRow(
          key: const Key('restoreBackup'),
          icon: Icons.settings_backup_restore,
          title: s.backupRestore,
          trailing: const KitChevron(),
          onTap: () => runRestore(context, ref),
        ),
        KitRow(
          key: const Key('deleteAllData'),
          icon: Icons.delete_forever_outlined,
          title: s.backupDeleteAll,
          danger: true,
          trailing: const KitChevron(),
          onTap: () => runDeleteAll(context, ref),
        ),
      ],
    );
  }
}

Future<void> runBackup(BuildContext context, WidgetRef ref) async {
  final s = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final pass = await showDialog<String>(
    context: context,
    builder: (_) => const _PassphraseDialog(confirm: true),
  );
  if (pass == null || !context.mounted) return;
  final done = await _withProgress(
    context,
    () => ref.read(backupActionsProvider).exportNow(pass),
  );
  messenger.showSnackBar(
    SnackBar(content: Text(done.error == null ? s.backupDone : s.backupFailed)),
  );
}

Future<void> runRestore(BuildContext context, WidgetRef ref) async {
  final s = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final bytes = await ref.read(backupFilePickerProvider)();
  if (bytes == null || !context.mounted) return;
  String? error;
  while (true) {
    if (!context.mounted) return;
    final pass = await showDialog<String>(
      context: context,
      builder: (_) => _PassphraseDialog(confirm: false, error: error),
    );
    if (pass == null || !context.mounted) return;
    final r = await _withProgress(
      context,
      () => ref.read(backupActionsProvider).restore(bytes, pass),
    );
    final e = r.error;
    if (e == null) {
      messenger.showSnackBar(SnackBar(content: Text(s.backupRestoreDone)));
      return;
    }
    final code = e is BackupException ? e.error : BackupError.restoreFailed;
    if (code != BackupError.wrongPassphrase) {
      messenger.showSnackBar(SnackBar(content: Text(s.backupError(code))));
      return;
    }
    // Ask again with the error shown under the field.
    error = s.backupError(code);
  }
}

Future<void> runDeleteAll(BuildContext context, WidgetRef ref) async {
  final s = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.maybeOf(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => const _DeleteAllDialog(),
  );
  if (ok != true || !context.mounted) return;
  final r = await _withProgress(
    context,
    () => ref.read(backupActionsProvider).deleteAll(),
  );
  if (r.error != null) {
    messenger.showSnackBar(SnackBar(content: Text(s.backupDeleteFailed)));
  }
  router?.go('/onboarding');
}

Future<({Object? error})> _withProgress(
  BuildContext context,
  Future<void> Function() work,
) async {
  final nav = Navigator.of(context, rootNavigator: true);
  final s = context.l10n;
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(),
            ),
            const SizedBox(width: Space.l),
            Expanded(child: Text(s.backupWorking)),
          ],
        ),
      ),
    ),
  );
  nav.push(route);
  Object? error;
  try {
    await work();
  } catch (e) {
    error = e;
  }
  // Remove only the progress dialog: the page below may have changed.
  if (route.isActive) nav.removeRoute(route);
  return (error: error);
}

ShapeBorder get _dialogShape =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.section));

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog({required this.confirm, this.error});
  final bool confirm;
  final String? error;

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _pass = TextEditingController();
  final _again = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.error;
  }

  @override
  void dispose() {
    _pass.dispose();
    _again.dispose();
    super.dispose();
  }

  void _submit() {
    final s = context.l10n;
    final p = _pass.text;
    if (widget.confirm) {
      if (p.length < minPassphraseLength) {
        setState(() => _error = s.backupTooShort);
        return;
      }
      if (p != _again.text) {
        setState(() => _error = s.backupMismatch);
        return;
      }
    } else if (p.isEmpty) {
      return;
    }
    Navigator.of(context).pop(p);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    return AlertDialog(
      backgroundColor: c.surface,
      elevation: 0,
      shape: _dialogShape,
      title: Text(
        widget.confirm ? s.backupExportTitle : s.backupRestore,
        style: MuiedType.headline.copyWith(color: c.ink),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.confirm ? s.backupExportBody : s.backupRestoreBody,
              style: MuiedType.body.copyWith(color: c.inkMuted),
            ),
            const SizedBox(height: Space.l),
            TextField(
              key: const Key('passphraseField'),
              controller: _pass,
              obscureText: true,
              autofocus: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: s.backupPassphrase,
                errorText: widget.confirm ? null : _error,
              ),
              onSubmitted: (_) => widget.confirm ? null : _submit(),
            ),
            if (widget.confirm) ...[
              const SizedBox(height: Space.m),
              TextField(
                key: const Key('passphraseAgainField'),
                controller: _again,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: s.backupConfirmPassphrase,
                  errorText: _error,
                ),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.backupCancel),
        ),
        TextButton(
          key: const Key('passphraseSubmit'),
          onPressed: _submit,
          child: Text(widget.confirm ? s.backupCreate : s.backupRestoreAction),
        ),
      ],
    );
  }
}

/// Typed confirmation: accepts "DELETE" or «حذف».
bool isDeleteConfirmation(String text) {
  final t = text.trim();
  return t == 'DELETE' || t == 'حذف';
}

class _DeleteAllDialog extends StatefulWidget {
  const _DeleteAllDialog();

  @override
  State<_DeleteAllDialog> createState() => _DeleteAllDialogState();
}

class _DeleteAllDialogState extends State<_DeleteAllDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final ok = isDeleteConfirmation(_text.text);
    return AlertDialog(
      backgroundColor: c.surface,
      elevation: 0,
      shape: _dialogShape,
      title: Text(
        s.backupDeleteTitle,
        style: MuiedType.headline.copyWith(color: c.danger),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.backupDeleteBody,
              style: MuiedType.body.copyWith(color: c.inkMuted),
            ),
            const SizedBox(height: Space.l),
            TextField(
              key: const Key('deleteConfirmField'),
              controller: _text,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: s.backupTypeToConfirm),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(s.backupCancel),
        ),
        TextButton(
          key: const Key('deleteConfirmButton'),
          style: TextButton.styleFrom(foregroundColor: c.danger),
          onPressed: ok ? () => Navigator.of(context).pop(true) : null,
          child: Text(s.backupDeleteAction),
        ),
      ],
    );
  }
}

extension on AppLocalizations {
  String backupError(BackupError e) => switch (e) {
    BackupError.wrongPassphrase => backupErrorWrongPassphrase,
    BackupError.notABackup => backupErrorNotABackup,
    BackupError.unsupportedVersion ||
    BackupError.newerSchema => backupErrorNewer,
    BackupError.corrupted => backupErrorCorrupted,
    BackupError.restoreFailed => backupErrorRestoreFailed,
  };
}
