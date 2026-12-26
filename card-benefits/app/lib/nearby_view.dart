import 'package:flutter/material.dart';

import 'card_tile.dart';
import 'models.dart';
import 'nearby.dart';
import 'theme.dart';

class NearbyView extends StatefulWidget {
  const NearbyView({
    super.key,
    required this.cards,
    required this.now,
    required this.source,
  });
  final List<CreditCard> cards;
  final DateTime now;
  final PlaceSource source;

  @override
  State<NearbyView> createState() => _NearbyViewState();
}

class _NearbyViewState extends State<NearbyView> {
  late final Future<List<Place>> places = widget.source.nearby();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: places,
    builder: (context, snap) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Nearby',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (widget.source.isSample)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'These are made-up places. Live nearby search is not '
                  'connected yet.',
                ),
              ),
            if (widget.cards.isEmpty)
              const Text('Add a card to get suggestions.')
            else if (snap.hasError)
              const Text('Could not load nearby places.')
            else if (!snap.hasData)
              const Center(child: CircularProgressIndicator())
            else
              for (final p in snap.data!) _tile(context, p),
          ],
        ),
      ),
    ),
  );

  Widget _tile(BuildContext context, Place p) {
    final s = adviseFor(p.category, widget.cards, widget.now);
    final card = s.credit?.card ?? s.best;
    final accent = Theme.of(context).colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text('${p.category} · ${p.miles} mi'),
            const SizedBox(height: 12),
            if (card == null)
              const Text('None of your cards has a reward or credit here.')
            else
              Row(
                children: [
                  CardTile(color: card.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pay with ${card.name}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        if (s.credit != null)
                          Text(
                            '\$${_num(s.credit!.left)} '
                            '${s.credit!.benefit.name} left · '
                            '${s.credit!.daysLeft == 0 ? 'ends today' : '${s.credit!.daysLeft} days'}',
                            style: TextStyle(color: Palette.of(context).warn),
                          )
                        else
                          Text('${_num(s.rate)}× on ${p.category}'),
                        if (s.credit != null &&
                            s.best != null &&
                            s.best != card)
                          Text(
                            'Highest reward: ${s.best!.name}, ${_num(s.rate)}×',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static String _num(double v) =>
      v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);
}
