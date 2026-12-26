import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'wordmark.dart';

/// Shown once, on the first start.
class Welcome extends StatelessWidget {
  const Welcome({super.key, required this.onStart});
  final VoidCallback onStart;

  static const _points = [
    (
      Icons.timer_outlined,
      'Use it before you lose it',
      'See every credit and its deadline in one place.',
    ),
    (
      Icons.star_outline,
      'Pick the right card',
      'Know which of your cards earns the most.',
    ),
    (
      Icons.lock_outline,
      'Private by design',
      'No bank login and no card numbers.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      // On a foldable, stay on one side of the hinge.
      body: DisplayFeatureSubScreen(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 24 * (1 - t)),
                    child: child,
                  ),
                ),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(28),
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          AppIconChoice.classic.asset,
                          width: 96,
                          height: 96,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Welcome to',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                    const Center(child: Wordmark(size: 44)),
                    const SizedBox(height: 4),
                    Text(
                      'Get more from the cards you already have.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.primary, fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    for (final (icon, title, sub) in _points)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon, color: scheme.primary),
                        title: Text(title),
                        subtitle: Text(sub),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: onStart,
                      child: const Text('Get started'),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Free for two cards. No subscription.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
