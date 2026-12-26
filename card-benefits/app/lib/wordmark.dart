import 'package:flutter/material.dart';

/// The name as drawn in the brand: lowercase, light and widely spaced.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    'credvo',
    semanticsLabel: 'Credvo',
    style: TextStyle(
      fontFamily: 'Jost',
      fontWeight: FontWeight.w300,
      fontSize: size,
      letterSpacing: size * 0.06,
      height: 1.2,
    ),
  );
}
