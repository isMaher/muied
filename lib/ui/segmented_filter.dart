import 'package:flutter/material.dart';

import 'tokens.dart';

@immutable
class FilterSegment<T> {
  const FilterSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Segmented control on a soft track. Fixed mode shares the width equally
/// (2 to 4 short options); [scrollable] sizes segments to their labels and
/// scrolls horizontally (record type filter).
class SegmentedFilter<T> extends StatelessWidget {
  const SegmentedFilter({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.scrollable = false,
    this.padding = EdgeInsetsDirectional.zero,
  });

  final List<FilterSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool scrollable;

  /// Outer padding. In scrollable mode it scrolls with the content, so the
  /// track can bleed to the screen edge.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = context.motion();

    Widget segment(FilterSegment<T> s) {
      final on = s.value == selected;
      final fg = on ? c.ink : c.inkMuted;
      return Semantics(
        container: true,
        button: true,
        selected: on,
        inMutuallyExclusiveGroup: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: on ? null : () => onChanged(s.value),
          // The track's vertical padding is part of the hit area, so each
          // segment is a 48dp target.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: AnimatedContainer(
              duration: d,
              curve: Motion.curve,
              height: 42,
              alignment: Alignment.center,
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: scrollable ? Space.m : Space.xs,
              ),
              decoration: BoxDecoration(
                color: on
                    ? (c.isDark ? c.line : c.surface)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: on && !c.isDark ? c.line : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (s.icon != null) ...[
                    Icon(s.icon, size: 16, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        s.label,
                        maxLines: 1,
                        style: MuiedType.label.copyWith(
                          color: fg,
                          fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget track(Widget child) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(Radii.control),
      ),
      child: child,
    );

    if (scrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: track(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (final s in segments) segment(s)],
          ),
        ),
      );
    }
    return Padding(
      padding: padding,
      child: track(
        Row(children: [for (final s in segments) Expanded(child: segment(s))]),
      ),
    );
  }
}
