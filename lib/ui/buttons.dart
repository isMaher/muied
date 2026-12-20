import 'package:flutter/material.dart';

import 'tokens.dart';

const double _kButtonHeight = 44;

Widget _content(String label, IconData? icon, bool loading, Color spinner) {
  if (loading) {
    return SizedBox.square(
      dimension: 16,
      child: CircularProgressIndicator(strokeWidth: 2, color: spinner),
    );
  }
  final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
  if (icon == null) return text;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18),
      const SizedBox(width: Space.s),
      Flexible(child: text),
    ],
  );
}

/// Filled primary action. 44 high, radius 12, label 14/600.
/// One per screen. [danger] gives the coral treatment (SOS, delete).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shows a spinner and ignores taps.
  final bool loading;

  /// Fills the available width.
  final bool expand;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = danger ? c.onDanger : c.onPrimary;
    return AbsorbPointer(
      absorbing: loading,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: Size(expand ? double.infinity : 64, _kButtonHeight),
          maximumSize: const Size(double.infinity, _kButtonHeight),
          backgroundColor: danger ? c.danger : c.primary,
          foregroundColor: fg,
        ),
        child: _content(label, icon, loading, fg),
      ),
    );
  }
}

/// Outlined hairline action. Same metrics as [PrimaryButton].
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  /// Coral label for destructive secondary actions.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = danger ? c.danger : c.ink;
    return AbsorbPointer(
      absorbing: loading,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(expand ? double.infinity : 64, _kButtonHeight),
          maximumSize: const Size(double.infinity, _kButtonHeight),
          foregroundColor: fg,
          side: BorderSide(color: c.line),
        ),
        child: _content(label, icon, loading, fg),
      ),
    );
  }
}

/// Inline text action ("Show all", "Skip").
class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Defaults to primary (or the band's text color inside a band).
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: color == null ? null : TextButton.styleFrom(foregroundColor: color),
        child: _content(label, icon, false, Colors.transparent),
      );
}

/// Full-width bar pinned to the bottom of a form or detail page.
/// The primary action sits at the end side; the secondary (Cancel) is
/// outlined. Pass it as `MuiedScaffold.bottomBar`.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.primaryIcon,
    this.secondaryIcon,
    this.primaryLoading = false,
    this.primaryDanger = false,
  });

  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final IconData? primaryIcon;
  final IconData? secondaryIcon;
  final bool primaryLoading;
  final bool primaryDanger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.screen,
            Space.m,
            Space.screen,
            Space.m,
          ),
          child: Row(
            children: [
              if (secondaryLabel != null) ...[
                Expanded(
                  child: SecondaryButton(
                    label: secondaryLabel!,
                    icon: secondaryIcon,
                    onPressed: onSecondary,
                    expand: true,
                  ),
                ),
                const SizedBox(width: Space.m),
              ],
              Expanded(
                child: PrimaryButton(
                  label: primaryLabel,
                  icon: primaryIcon,
                  onPressed: onPrimary,
                  loading: primaryLoading,
                  danger: primaryDanger,
                  expand: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
