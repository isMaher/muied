import 'package:flutter/material.dart';

import 'tokens.dart';

@immutable
class MuiedNavDestination {
  const MuiedNavDestination({
    required this.icon,
    required this.label,
    this.selectedIcon,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
}

/// The app's bottom bar: icon plus label, the active item marked by a teal
/// pill behind the icon. Hairline on top, no elevation.
class MuiedBottomNav extends StatelessWidget {
  const MuiedBottomNav({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<MuiedNavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;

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
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < destinations.length; i++)
                  Expanded(
                    child: MuiedNavItem(
                      key: ValueKey('nav-$i'),
                      destination: destinations[i],
                      selected: i == currentIndex,
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One destination of [MuiedBottomNav].
class MuiedNavItem extends StatelessWidget {
  const MuiedNavItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final MuiedNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = destination;
    return Semantics(
      button: true,
      selected: selected,
      label: d.label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: onTap,
          highlightShape: BoxShape.rectangle,
          containedInkWell: true,
          splashColor: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: context.motion(),
                curve: Motion.curve,
                width: 52,
                height: 28,
                decoration: BoxDecoration(
                  color: selected ? c.primary : c.primary.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(
                  selected ? (d.selectedIcon ?? d.icon) : d.icon,
                  size: 20,
                  color: selected ? c.onPrimary : c.inkMuted,
                ),
              ),
              const SizedBox(height: Space.xs),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 2),
                child: Text(
                  d.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MuiedType.caption.copyWith(
                    color: selected ? c.ink : c.inkMuted,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
