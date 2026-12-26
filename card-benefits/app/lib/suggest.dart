import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'store.dart';

/// Spending the user can enter, per year estimates are made from per month.
const spendLabels = {
  'dining': 'Dining',
  'groceries': 'Groceries',
  'gas': 'Gas and EV charging',
  'travel': 'Travel',
  'other': 'Everything else',
};

class Rate {
  const Rate(this.rate, {this.cap, this.limits = false});
  final double rate;

  /// Yearly spending the rate applies to; the base rate applies above it.
  final double? cap;

  /// The terms mention a limit that is not counted here.
  final bool limits;
}

class Offer {
  Offer(this.issuer, this.name, this.fee, this.rates);
  final String issuer, name;
  final double fee;
  final Map<String, Rate> rates;

  factory Offer.fromJson(Map<String, dynamic> j) => Offer(
    j['issuer'] as String,
    j['name'] as String,
    (j['fee'] as num).toDouble(),
    (j['rates'] as Map).map(
      (k, v) => MapEntry(
        k as String,
        Rate(
          (v['rate'] as num).toDouble(),
          cap: (v['cap'] as num?)?.toDouble(),
          limits: v['limits'] as bool,
        ),
      ),
    ),
  );

  /// Dollars earned on [yearly] spending in [category], at 1 cent a point.
  double earns(String category, double yearly) {
    final base = rates['other']!.rate;
    final r = rates[category] ?? rates['other']!;
    final counted = min(yearly, r.cap ?? yearly);
    return (counted * r.rate + (yearly - counted) * base) / 100;
  }
}

/// The best rate the user's own cards give for [category].
double ownRate(List<CreditCard> cards, String category) {
  final names = {
    category,
    if (category == 'other') 'everything',
    if (category == 'other') 'everything else',
  };
  var best = 0.0;
  for (final c in cards) {
    double? specific, base;
    for (final e in c.rates.entries) {
      final k = e.key.toLowerCase();
      if (names.contains(k)) specific = e.value;
      if (k == 'everything' || k == 'everything else') base = e.value;
    }
    best = max(best, specific ?? base ?? 0);
  }
  return best;
}

/// What adding a card would earn in a year beyond the user's cards, after its
/// fee. Only cards that come out ahead, best first.
List<(Offer, double)> suggest(
  List<Offer> offers,
  List<CreditCard> mine,
  Map<String, double> monthly,
) {
  final owned = {for (final c in mine) c.name.toLowerCase()};
  final out = <(Offer, double)>[];
  for (final o in offers) {
    if (owned.contains(o.name.toLowerCase())) continue;
    var gain = -o.fee;
    for (final category in spendLabels.keys) {
      final yearly = (monthly[category] ?? 0) * 12;
      final now = yearly * ownRate(mine, category) / 100;
      gain += max(o.earns(category, yearly) - now, 0);
    }
    if (gain > 0) out.add((o, gain));
  }
  // At equal value, the lower fee first.
  out.sort((a, b) {
    final byGain = b.$2.compareTo(a.$2);
    return byGain != 0 ? byGain : a.$1.fee.compareTo(b.$1.fee);
  });
  return out;
}

class SuggestScreen extends StatefulWidget {
  const SuggestScreen(this.store, {super.key});
  final Store store;

  @override
  State<SuggestScreen> createState() => _SuggestScreenState();
}

class _SuggestScreenState extends State<SuggestScreen> {
  List<Offer>? offers;
  String checked = '';
  late final Map<String, double> monthly = Map.of(widget.store.spend);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final j = jsonDecode(
      await rootBundle.loadString('assets/suggestions.json'),
    ) as Map<String, dynamic>;
    if (!mounted) return;
    setState(() {
      checked = j['checked'] as String;
      offers = [
        for (final c in j['cards'] as List)
          Offer.fromJson(c as Map<String, dynamic>),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = offers;
    final found = all == null
        ? <(Offer, double)>[]
        : suggest(all, widget.store.cards, monthly).take(5).toList();
    final entered = monthly.values.any((v) => v > 0);
    return Scaffold(
      appBar: AppBar(title: const Text('Cards worth a look')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('What do you spend in a typical month?'),
              for (final e in spendLabels.entries)
                TextFormField(
                  key: ValueKey(e.key),
                  initialValue: monthly[e.key]?.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: e.value,
                    prefixText: '\$ ',
                  ),
                  onChanged: (text) {
                    final v = double.tryParse(text.trim());
                    setState(() {
                      monthly[e.key] = v != null && v.isFinite && v > 0 ? v : 0;
                    });
                    widget.store.setSpend(monthly);
                  },
                ),
              const SizedBox(height: 16),
              if (all == null)
                const Center(child: CircularProgressIndicator())
              else if (!entered)
                const Text('Enter your spending to see suggestions.')
              else if (found.isEmpty)
                const Text('Your cards already do as well as any we compare.')
              else
                for (final (offer, gain) in found) _tile(offer, gain),
              const SizedBox(height: 16),
              Text(
                'Estimates, not financial advice. Points and miles count as '
                '1 cent each. Welcome offers, credits and approval are not '
                'included. ${all?.length ?? 0} cards compared, rates checked '
                '$checked; confirm terms with the bank. Credvo is not paid '
                'for these suggestions.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(Offer o, double gain) {
    final rates = [
      for (final e in spendLabels.entries)
        if (o.rates[e.key] case final r?)
          '${e.value} ${r.rate == r.rate.roundToDouble() ? r.rate.toStringAsFixed(0) : r.rate}%',
    ].join(' · ');
    return Card(
      child: ListTile(
        title: Text('${o.issuer} ${o.name}'),
        subtitle: Text(
          'About \$${gain.toStringAsFixed(0)} more a year, after the '
          '\$${o.fee.toStringAsFixed(0)} fee\n$rates'
          '${o.rates.values.any((r) => r.limits) ? '\nLimits may apply' : ''}',
        ),
        isThreeLine: true,
      ),
    );
  }
}
