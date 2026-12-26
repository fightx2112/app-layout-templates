import 'package:flutter/material.dart';

import 'theme.dart';

typedef NavItem = ({IconData icon, IconData active, String label});

/// A floating navigation bar. The current tab opens into a pill with its name.
/// Vertical on wide screens.
class NavDock extends StatelessWidget {
  const NavDock({
    super.key,
    required this.items,
    required this.index,
    required this.onSelected,
    this.vertical = false,
  });
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelected;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final children = [for (var i = 0; i < items.length; i++) _item(context, i)];
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        // Lifted a little, so it shows against a black background.
        color: Color.alphaBlend(const Color(0x12FFFFFF), palette.panel),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: palette.accent.withValues(alpha: 0.18)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: vertical
          ? Column(mainAxisSize: MainAxisSize.min, children: children)
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: children,
            ),
    );
  }

  Widget _item(BuildContext context, int i) {
    final item = items[i];
    final on = i == index;
    final still = MediaQuery.disableAnimationsOf(context);
    const ink = Color(0xFF111111);
    final button = Semantics(
      button: true,
      selected: on,
      label: item.label,
      excludeSemantics: true,
      onTap: () => onSelected(i),
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => onSelected(i),
          child: AnimatedContainer(
            duration: Duration(milliseconds: still ? 0 : 250),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
            padding: EdgeInsets.symmetric(horizontal: on && !vertical ? 18 : 0),
            decoration: BoxDecoration(
              color: on ? Palette.of(context).accent : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: AnimatedSize(
              duration: Duration(milliseconds: still ? 0 : 250),
              curve: Curves.easeOutCubic,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      on ? item.active : item.icon,
                      color: on ? ink : Colors.white70,
                    ),
                    if (on && !vertical) ...[
                      const SizedBox(width: 8),
                      Text(
                        item.label,
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Only the open pill may shrink when space or large text demands it.
    final sized = Material(type: MaterialType.transparency, child: button);
    return on && !vertical ? Flexible(child: sized) : sized;
  }
}
