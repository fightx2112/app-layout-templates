import 'package:flutter/material.dart';

/// Colors a user can give a card. Saved by name, so the order may change.
/// The tiles are our own design: no bank art, logos or network marks.
const tileColors = <String, Color>{
  'black': Color(0xFF1B1B1D),
  'gold': Color(0xFFCBA75C),
  'silver': Color(0xFFC7CBD1),
  'navy': Color(0xFF1D3461),
  'blue': Color(0xFF2563A8),
  'green': Color(0xFF1F5C45),
  'burgundy': Color(0xFF6E2036),
  'rose': Color(0xFFD9A299),
};

/// A small card-shaped tile. With [name] it is large enough to label.
class CardTile extends StatelessWidget {
  const CardTile({super.key, required this.color, this.name, this.width = 48});
  final String color;
  final String? name;
  final double width;

  @override
  Widget build(BuildContext context) {
    final fill = tileColors[color] ?? tileColors['black']!;
    final ink = fill.computeLuminance() > 0.35 ? Colors.black : Colors.white;
    return Container(
      width: width,
      height: width / 1.586, // the shape of a payment card
      padding: EdgeInsets.all(width * 0.08),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(width * 0.06),
        border: Border.all(color: ink.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: width * 0.16,
            height: width * 0.12,
            decoration: BoxDecoration(
              color: ink.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(width * 0.025),
            ),
          ),
          if (name != null) ...[
            const Spacer(),
            Text(
              name!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: ink,
                fontSize: width * 0.07,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Swatches for choosing a tile color.
class ColorChoice extends StatelessWidget {
  const ColorChoice({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    children: [
      for (final e in tileColors.entries)
        IconButton(
          tooltip: '${e.key[0].toUpperCase()}${e.key.substring(1)}',
          isSelected: e.key == value,
          onPressed: () => onChanged(e.key),
          icon: Icon(Icons.circle, color: e.value, size: 28),
          selectedIcon: Icon(Icons.check_circle, color: e.value, size: 28),
          style: IconButton.styleFrom(
            // Outlined, so the black swatch shows on a dark theme.
            side: BorderSide(
              color: e.key == value
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
            ),
          ),
        ),
    ],
  );
}
