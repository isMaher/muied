import 'package:flutter/material.dart';

import '../../../core/models/enums.dart';
import '../../../ui/tokens.dart';

IconData recordTypeIcon(RecordType t) => switch (t) {
  RecordType.visit => Icons.medical_services_outlined,
  RecordType.lab => Icons.science_outlined,
  RecordType.prescription => Icons.receipt_long_outlined,
  RecordType.imaging => Icons.image_search_outlined,
  RecordType.vaccine => Icons.vaccines_outlined,
  RecordType.other => Icons.description_outlined,
};

/// Tint for the soft circle behind a type glyph.
Color recordTypeTint(MuiedColors c, RecordType t) => switch (t) {
  RecordType.visit => c.primary,
  RecordType.lab => c.accent,
  RecordType.prescription => c.warning,
  RecordType.imaging => c.primaryDeep,
  RecordType.vaccine => c.success,
  RecordType.other => c.inkMuted,
};

/// Teal band with a title row, and a light sheet with a large top radius
/// overlapping it. Swap for the shared MuiedScaffold (compact) later.
class RecordsCompactHeader extends StatelessWidget {
  const RecordsCompactHeader({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
    this.actions = const [],
    this.showBack = false,
  });

  final String title;
  final Widget body;
  final Widget? bottom;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Scaffold(
      backgroundColor: c.primaryDeep,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: SizedBox(
              height: 60,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: Space.s,
                  end: Space.s,
                ),
                child: Row(
                  children: [
                    if (showBack)
                      IconButton(
                        key: const ValueKey('records-back'),
                        icon: const Icon(Icons.arrow_back),
                        tooltip: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        color: Colors.white,
                        // maybePop so a form's unsaved-changes guard runs.
                        onPressed: () => Navigator.maybePop(context),
                      )
                    else
                      const SizedBox(width: Space.m),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MuiedType.headline.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    ...actions,
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(Radii.hero),
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: DefaultTextStyle(
                  style: MuiedType.body.copyWith(color: c.ink),
                  child: Column(
                    children: [
                      Expanded(child: body),
                      ?bottom,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum ThinButtonKind { primary, secondary, tonal }

/// Small, thin button: 40 high, radius 12, semibold. Its tap target is
/// 48 high.
class ThinButton extends StatelessWidget {
  const ThinButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = ThinButtonKind.secondary,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final ThinButtonKind kind;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final enabled = onPressed != null;
    final (bg, fg, border) = switch (kind) {
      ThinButtonKind.primary => (c.primary, _on(c.primary), Colors.transparent),
      ThinButtonKind.tonal => (
        c.accentSoft,
        c.primaryDeepOrPrimary(context),
        Colors.transparent,
      ),
      ThinButtonKind.secondary => (Colors.transparent, c.ink, c.line),
    };
    // Taps just above or below the 40dp button still count: 48dp target.
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: _button(c, enabled, bg, fg, border),
        ),
      ),
    );
  }

  Widget _button(
    MuiedColors c,
    bool enabled,
    Color bg,
    Color fg,
    Color border,
  ) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          side: BorderSide(color: border),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(Radii.control),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 64),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: Space.l,
                vertical: Space.s,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: fg),
                    const SizedBox(width: Space.s),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MuiedType.label.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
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

  static Color _on(Color bg) =>
      ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
      ? Colors.white
      : const Color(0xFF0E1718);
}

extension on MuiedColors {
  Color primaryDeepOrPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? ink : primaryDeep;
}

/// Full-width bar pinned at the bottom with hairline top border.
class RecordsBottomActionBar extends StatelessWidget {
  const RecordsBottomActionBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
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
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: Space.s),
                Expanded(child: children[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft-tinted 40px circle with the type glyph.
class RecordTypeGlyph extends StatelessWidget {
  const RecordTypeGlyph({super.key, required this.type, this.size = 40});

  final RecordType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final tint = recordTypeTint(c, type);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint.withValues(alpha: 0.14),
      ),
      child: Icon(recordTypeIcon(type), size: size * 0.5, color: tint),
    );
  }
}

/// Segmented row: one track, the selected segment is a raised surface.
class RecordsSegmentedRow<T> extends StatelessWidget {
  const RecordsSegmentedRow({
    super.key,
    required this.segments,
    required this.isSelected,
    required this.onTap,
  });

  /// (value, label, key)
  final List<(T, String, Key)> segments;
  final bool Function(T) isSelected;
  final ValueChanged<T> onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
      // 48 high; each segment's hit area includes the track's padding.
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(Radii.control),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final (value, label, key) in segments)
            Builder(
              builder: (context) {
                final sel = isSelected(value);
                return Semantics(
                  container: true,
                  selected: sel,
                  button: true,
                  inMutuallyExclusiveGroup: true,
                  child: GestureDetector(
                    key: key,
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(value),
                    child: AnimatedContainer(
                      duration: Motion.fast,
                      curve: Motion.curve,
                      alignment: Alignment.center,
                      margin: const EdgeInsetsDirectional.only(
                        end: 2,
                        top: Space.xs,
                        bottom: Space.xs,
                      ),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: Space.l,
                      ),
                      decoration: BoxDecoration(
                        color: sel ? c.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(Radii.control - 4),
                        border: Border.all(
                          color: sel ? c.line : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        label,
                        style: MuiedType.label.copyWith(
                          color: sel ? c.ink : c.inkMuted,
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Label above, soft filled input, no floating label.
class RecordsLabeledField extends StatelessWidget {
  const RecordsLabeledField({
    super.key,
    required this.label,
    this.fieldKey,
    this.controller,
    this.validator,
    this.minLines = 1,
    this.maxLines = 1,
  });

  final String label;
  final Key? fieldKey;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final int minLines, maxLines;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return RecordsFieldShell(
      label: label,
      child: TextFormField(
        key: fieldKey,
        controller: controller,
        validator: validator,
        minLines: minLines,
        maxLines: maxLines,
        style: MuiedType.body.copyWith(color: c.ink),
        textInputAction: maxLines == 1
            ? TextInputAction.next
            : TextInputAction.newline,
        decoration: recordsFieldDecoration(c),
      ),
    );
  }
}

InputDecoration recordsFieldDecoration(MuiedColors c) {
  OutlineInputBorder b(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Radii.control),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    filled: true,
    fillColor: c.surfaceMuted,
    isDense: true,
    contentPadding: const EdgeInsetsDirectional.symmetric(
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

class RecordsFieldShell extends StatelessWidget {
  const RecordsFieldShell({
    super.key,
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: Space.xs + 2),
            child: Text(
              label,
              style: MuiedType.label.copyWith(
                color: c.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Line illustration: a document with a paperclip.
class RecordsEmptyState extends StatelessWidget {
  const RecordsEmptyState({
    super.key,
    required this.title,
    required this.body,
    this.actionLabel,
    this.actionKey,
    this.onAction,
    this.glyph = false,
  });

  final String title, body;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;
  final bool glyph;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(Space.x3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 96,
              height: 96,
              child: CustomPaint(
                painter: _DocPainter(c.primary, c.accent, c.accentSoft),
              ),
            ),
            const SizedBox(height: Space.xxl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: MuiedType.headline.copyWith(color: c.ink),
            ),
            const SizedBox(height: Space.s),
            Text(
              body,
              textAlign: TextAlign.center,
              style: MuiedType.body.copyWith(color: c.inkMuted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: Space.xxl),
              ThinButton(
                key: actionKey,
                label: actionLabel!,
                kind: ThinButtonKind.primary,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DocPainter extends CustomPainter {
  _DocPainter(this.line, this.accent, this.soft);
  final Color line, accent, soft;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final fill = Paint()..color = soft;
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final page = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * .2, h * .08, w * .6, h * .84),
      const Radius.circular(10),
    );
    canvas.drawRRect(page, fill);
    canvas.drawRRect(page, stroke);
    final text = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = h * (.42 + i * .12);
      canvas.drawLine(
        Offset(w * .32, y),
        Offset(w * (i == 3 ? .5 : .68), y),
        text,
      );
    }
    final clip = Path()
      ..moveTo(w * .66, h * .02)
      ..lineTo(w * .66, h * .3)
      ..arcToPoint(
        Offset(w * .56, h * .3),
        radius: Radius.circular(w * .05),
        clockwise: false,
      )
      ..lineTo(w * .56, h * .08);
    canvas.drawPath(clip, stroke);
  }

  @override
  bool shouldRepaint(_DocPainter o) =>
      o.line != line || o.accent != accent || o.soft != soft;
}
