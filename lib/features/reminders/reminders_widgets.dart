import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../ui/fit_words.dart';
import '../../ui/tokens.dart';

// Visual pieces for the reminders feature, built only from the design tokens.
// Named Rem* so they can later be swapped for shared lib/ui components.

String two(int n) => n.toString().padLeft(2, '0');

const _semibold = FontWeight.w600;

/// Thin button: 40 high, radius 12, semibold. Filled when [primary].
class RemButton extends StatelessWidget {
  const RemButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.control),
      side: primary ? BorderSide.none : BorderSide(color: c.line),
    );
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: Space.xl),
        backgroundColor: primary ? c.primary : Colors.transparent,
        foregroundColor: primary
            ? (Theme.of(context).brightness == Brightness.dark
                  ? c.background
                  : Colors.white)
            : c.ink,
        shape: shape,
        textStyle: MuiedType.label.copyWith(fontWeight: _semibold),
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

/// Text-only action in the primary color.
class RemTextAction extends StatelessWidget {
  const RemTextAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.danger = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
        foregroundColor: danger ? c.danger : c.primary,
        textStyle: MuiedType.label.copyWith(fontWeight: _semibold),
      ),
      child: Text(label),
    );
  }
}

/// Segmented control: a muted track with a raised selected segment.
class RemSegmentedFilter extends StatelessWidget {
  const RemSegmentedFilter({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    // Equal segments while every label fits. At large text each segment
    // gets the width of its longest word instead, and the labels shrink
    // only if even that does not fit, so no word breaks in the middle.
    return LayoutBuilder(
      builder: (context, box) {
        const pad = 2 * Space.s + 2;
        final avail = box.maxWidth - 2 * Space.xs;
        final style = MuiedType.label.copyWith(fontWeight: _semibold);
        final words = [
          for (final l in labels) longestWordWidth(context, l, style),
        ];
        final equal = avail / labels.length - pad;
        var flex = [for (final _ in labels) 1];
        var scaler = MediaQuery.textScalerOf(context);
        if (words.any((w) => w > equal)) {
          final total = words.fold(0.0, (a, w) => a + w);
          final ratio = (avail - labels.length * pad) / total;
          scaler = scaledBy(scaler, ratio);
          final fit = ratio >= 1 ? 1.0 : ratio * 0.98;
          // Room left over is shared equally, so short labels are not cramped.
          final spare = ratio >= 1
              ? (avail - labels.length * pad - total) / labels.length
              : 0.0;
          flex = [for (final w in words) ((w * fit + pad + spare) * 10).ceil()];
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: _segments(c, flex),
        );
      },
    );
  }

  Widget _segments(MuiedColors c, List<int> flex) {
    return Container(
      // Vertical padding sits inside each segment's hit area (48dp).
      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(Radii.control),
      ),
      // Segments share the tallest one's height when a label wraps.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                flex: flex[i],
                child: Semantics(
                  container: true,
                  button: true,
                  selected: i == selected,
                  inMutuallyExclusiveGroup: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.xs),
                      child: AnimatedContainer(
                        duration: Motion.fast,
                        curve: Motion.curve,
                        constraints: const BoxConstraints(minHeight: 40),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.s,
                          vertical: Space.xs,
                        ),
                        decoration: BoxDecoration(
                          color: i == selected ? c.surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            Radii.control - 4,
                          ),
                          border: Border.all(
                            color: i == selected ? c.line : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          style: MuiedType.label.copyWith(
                            fontWeight: i == selected
                                ? _semibold
                                : FontWeight.w500,
                            color: i == selected ? c.ink : c.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Section title with an optional trailing hint.
class RemSectionHeader extends StatelessWidget {
  const RemSectionHeader(this.title, {super.key, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: Space.xxl,
        bottom: Space.s,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: MuiedType.headline.copyWith(color: c.ink),
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: MuiedType.caption.copyWith(color: c.inkMuted),
            ),
        ],
      ),
    );
  }
}

/// Small pill with tabular numbers: "in 2 days", "2h 13m left".
class RemCountdownPill extends StatelessWidget {
  const RemCountdownPill(
    this.label, {
    super.key,
    this.muted = false,
    this.urgent = false,
  });
  final String label;
  final bool muted;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final bg = muted
        ? c.surfaceMuted
        : urgent
        ? c.dangerSoft
        : c.accentSoft;
    final fg = muted
        ? c.inkMuted
        : urgent
        ? c.danger
        : c.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: MuiedType.number.copyWith(
          fontSize: 12,
          height: 16 / 12,
          color: fg,
        ),
      ),
    );
  }
}

/// A list row: soft glyph circle, title, one-line secondary text, trailing.
class RemReminderTile extends StatelessWidget {
  const RemReminderTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    // With large text the trailing pill moves under the subtitle so the
    // title keeps its width and can wrap.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;
    return Semantics(
      container: true,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.m),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: c.primary),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: stacked ? 3 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: MuiedType.body.copyWith(
                        fontWeight: _semibold,
                        color: c.ink,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: stacked ? 3 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.label.copyWith(color: c.inkMuted),
                      ),
                    if (stacked && trailing != null) ...[
                      const SizedBox(height: Space.xs),
                      trailing!,
                    ],
                  ],
                ),
              ),
              if (!stacked && trailing != null) ...[
                const SizedBox(width: Space.s),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hairline divider.
class RemDivider extends StatelessWidget {
  const RemDivider({super.key});
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, thickness: 1, color: MuiedColors.of(context).line);
}

/// Bottom bar for forms and pages: hairline on top, buttons at the thumb.
class RemBottomActionBar extends StatelessWidget {
  const RemBottomActionBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.m,
            Space.screen,
            Space.m,
          ),
          child: Row(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: Space.m),
                Expanded(child: children[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact page header: back, title. Used by the forms.
class RemFormHeader extends StatelessWidget {
  const RemFormHeader(this.title, {super.key, required this.onBack});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.s,
        Space.s,
        Space.screen,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_ios_new, size: 18, color: c.ink),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MuiedType.title.copyWith(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}

InputDecoration _fieldDecoration(MuiedColors c, {String? hint}) {
  OutlineInputBorder b(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Radii.control),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: MuiedType.body.copyWith(color: c.inkMuted),
    filled: true,
    fillColor: c.surfaceMuted,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: Space.l,
      vertical: Space.m,
    ),
    border: b(Colors.transparent),
    enabledBorder: b(Colors.transparent),
    focusedBorder: b(c.primary),
    errorBorder: b(c.danger),
    focusedErrorBorder: b(c.danger),
    errorStyle: MuiedType.caption.copyWith(color: c.danger),
  );
}

Widget _label(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.only(bottom: Space.s),
  child: Text(
    text,
    style: MuiedType.label.copyWith(
      fontWeight: _semibold,
      color: MuiedColors.of(context).ink,
    ),
  ),
);

/// Label above, soft filled input, no floating label.
class RemLabeledField extends StatelessWidget {
  const RemLabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.maxLines = 1,
    this.hint,
    this.digitsOnly = false,
  });
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final int maxLines;
  final String? hint;

  /// Whole numbers only, with the number keyboard.
  final bool digitsOnly;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, label),
          TextFormField(
            controller: controller,
            validator: validator,
            maxLines: maxLines,
            minLines: maxLines,
            keyboardType: digitsOnly ? TextInputType.number : null,
            inputFormatters: digitsOnly
                ? [FilteringTextInputFormatter.digitsOnly]
                : null,
            style: MuiedType.body.copyWith(color: c.ink),
            cursorColor: c.primary,
            decoration: _fieldDecoration(c, hint: hint),
          ),
        ],
      ),
    );
  }
}

/// Tap-to-pick field (date, time, date and time) with the same look.
class RemPickerField extends StatelessWidget {
  const RemPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder,
    this.error,
    this.trailing,
    this.icon = Icons.calendar_today_outlined,
  });
  final String label;
  final String? value;
  final String? placeholder;
  final String? error;
  final VoidCallback onTap;
  final Widget? trailing;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, label),
          Material(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(Radii.control),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(Radii.control),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: error == null ? null : Border.all(color: c.danger),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        value ?? placeholder ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.body.copyWith(
                          color: value == null ? c.inkMuted : c.ink,
                        ),
                      ),
                    ),
                    trailing ?? Icon(icon, size: 18, color: c.inkMuted),
                  ],
                ),
              ),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: Space.xs,
                start: Space.xs,
              ),
              child: Text(
                error!,
                style: MuiedType.caption.copyWith(color: c.danger),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dropdown styled like the other fields.
class RemDropdownField<T> extends StatelessWidget {
  const RemDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, label),
          DropdownButtonFormField<T>(
            initialValue: value,
            items: items,
            onChanged: onChanged,
            isExpanded: true,
            borderRadius: BorderRadius.circular(Radii.control),
            dropdownColor: c.surface,
            style: MuiedType.body.copyWith(color: c.ink),
            decoration: _fieldDecoration(c),
          ),
        ],
      ),
    );
  }
}

/// Removable time pill.
class RemTimePill extends StatelessWidget {
  const RemTimePill({super.key, required this.time, required this.onRemove});
  final String time;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    // A 36dp pill; the remove button's 48dp hit area overlaps its end.
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.only(
              start: Space.l,
              end: Space.xs + 32,
            ),
            height: 36,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              time,
              style: MuiedType.number.copyWith(fontSize: 14, color: c.primary),
            ),
          ),
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: 0,
            child: IconButton(
              onPressed: onRemove,
              tooltip: context.l10n.a11yRemove(time),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.close, size: 16, color: c.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Switch row with a label.
class RemSwitchRow extends StatelessWidget {
  const RemSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    // Label and on/off state are read as one switch.
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.l),
      child: MergeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: MuiedType.label.copyWith(
                  fontWeight: _semibold,
                  color: c.ink,
                ),
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeThumbColor: c.surface,
              activeTrackColor: c.primary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state: a small line drawing, one sentence, optional action.
class RemEmptyState extends StatelessWidget {
  const RemEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.schedule,
  });
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xl),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: CustomPaint(
              painter: _RingPainter(c.line, c.primary),
              child: Icon(icon, size: 20, color: c.primary),
            ),
          ),
          const SizedBox(width: Space.l),
          Expanded(
            child: Text(
              message,
              style: MuiedType.body.copyWith(color: c.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.ring, this.arc);
  final Color ring, arc;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(r, p..color = ring);
    canvas.drawArc(r, -1.57, 1.6, false, p..color = arc);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.ring != ring || o.arc != arc;
}

/// Large labeled choice for the add sheet.
class RemSheetChoice extends StatelessWidget {
  const RemSheetChoice({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.s),
      child: Semantics(
        container: true,
        button: true,
        child: Material(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.control),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Radii.control),
            child: Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 20, color: c.primary),
                  ),
                  const SizedBox(width: Space.l),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: MuiedType.body.copyWith(
                            fontWeight: _semibold,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: MuiedType.label.copyWith(color: c.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
