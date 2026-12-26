import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shows a short confetti burst with a message. It never blocks touches, and
/// shows the message only when the phone asks for reduced motion.
void celebrate(OverlayState overlay, String title, String detail) {
  HapticFeedback.mediumImpact();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Celebration(title, detail, () {
      entry.remove();
      entry.dispose();
    }),
  );
  overlay.insert(entry);
}

class _Celebration extends StatefulWidget {
  const _Celebration(this.title, this.detail, this.onDone);
  final String title, detail;
  final VoidCallback onDone;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  final pieces = List.generate(140, (i) => _Piece(Random(i)));

  @override
  void initState() {
    super.initState();
    controller.forward().then((_) => widget.onDone());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: Stack(
        children: [
          if (!MediaQuery.disableAnimationsOf(context))
            Positioned.fill(
              child: CustomPaint(
                painter: _Confetti(controller, pieces, [
                  accent,
                  const Color(0xFFFFF8E8),
                  const Color(0xFFB8924A),
                ]),
              ),
            ),
          Align(
            alignment: const Alignment(0, -0.25),
            child: Semantics(
              liveRegion: true,
              child: Material(
                elevation: 12,
                color: const Color(0xFF0B0B0C),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(color: accent),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          color: accent,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        widget.detail,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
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

class _Piece {
  _Piece(Random r)
    : x = r.nextDouble(),
      delay = r.nextDouble() * 0.25,
      speed = 0.9 + r.nextDouble() * 0.8,
      sway = r.nextDouble() * 2 * pi,
      size = 6 + r.nextDouble() * 6,
      color = r.nextInt(3);
  final double x, delay, speed, sway, size;
  final int color;
}

class _Confetti extends CustomPainter {
  _Confetti(this.time, this.pieces, this.colors) : super(repaint: time);
  final Animation<double> time;
  final List<_Piece> pieces;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final t = (time.value - p.delay) * p.speed * 1.4;
      if (t <= 0 || t >= 1.1) continue;
      canvas
        ..save()
        ..translate(
          p.x * size.width + sin(p.sway + t * 8) * 18,
          t * size.height - 10,
        )
        ..rotate(p.sway + t * 10)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.5,
          ),
          Paint()..color = colors[p.color],
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => false;
}
