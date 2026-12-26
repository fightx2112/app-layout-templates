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

/// The reward rates a card can have, as stored on [CreditCard].
const rateLabels = {
  'dining': 'Dining',
  'groceries': 'Groceries',
  'gas': 'Gas',
  'travel': 'Travel',
  'other': 'Everything',
};

/// Without a rate for everything else, a comparison would count the card as
/// earning nothing.
bool hasRates(CreditCard c) => c.rates.keys.any(
  (k) => const {'everything', 'everything else'}.contains(k.toLowerCase()),
);

const _issuers = {
  'american express': 'American Express',
  'amex': 'American Express',
  'chase': 'Chase',
  'capital one': 'Capital One',
  'citi': 'Citi',
  'wells fargo': 'Wells Fargo',
  'u.s. bank': 'U.S. Bank',
  'us bank': 'U.S. Bank',
  'discover': 'Discover',
};

/// A card name without its bank and filler words, and the bank if named.
(String, String?) _parts(String name) {
  var s = name.toLowerCase().replaceAll(RegExp(r'\(.*?\)'), ' ');
  String? issuer;
  for (final e in _issuers.entries) {
    final found = RegExp('(?<![a-z])${RegExp.escape(e.key)}(?![a-z])');
    if (found.hasMatch(s)) {
      issuer = e.value;
      s = s.replaceAll(found, ' ');
    }
  }
  s = s.replaceAll(RegExp(r'\b(the|card|credit)\b|[^a-z0-9+]'), '');
  return (s, issuer);
}

/// Whether [card] is [offer], however the user typed its name.
bool owns(CreditCard card, Offer offer) {
  final (name, issuer) = _parts(card.name);
  return name == _parts(offer.name).$1 &&
      (issuer == null || issuer == offer.issuer);
}

/// The offer as one of the user's cards, with its rates filled in.
CreditCard cardFor(Offer o) => CreditCard(
  id: '${o.issuer} ${o.name}',
  name: '${o.issuer} ${o.name}',
  fee: o.fee,
  rates: {for (final e in o.rates.entries) rateLabels[e.key]!: e.value.rate},
);

Future<(String, List<Offer>)> loadOffers() async {
  // Decoded here: loadString hands large files to another isolate, which adds
  // delay for a file this small.
  final bytes = await rootBundle.load('assets/suggestions.json');
  final j = jsonDecode(
    utf8.decode(Uint8List.sublistView(bytes)),
  ) as Map<String, dynamic>;
  return (
    j['checked'] as String,
    [
      for (final c in j['cards'] as List)
        Offer.fromJson(c as Map<String, dynamic>),
    ],
  );
}

/// Lets the user enter what a card earns. Saves only on Save.
Future<void> editRates(BuildContext context, Store store, CreditCard c) async {
  final text = {
    for (final label in rateLabels.values)
      label:
          c.rates.entries
              .where((e) => e.key.toLowerCase() == label.toLowerCase())
              .map((e) => '${e.value}'.replaceFirst(RegExp(r'\.0$'), ''))
              .firstOrNull ??
          (label == 'Everything' ? '1' : ''),
  };
  final save = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('What ${c.name} earns'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Percent back, or points per dollar.'),
            for (final label in rateLabels.values)
              TextFormField(
                key: ValueKey('rate-$label'),
                initialValue: text[label],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: label == 'Everything' ? 'Everything else' : label,
                ),
                onChanged: (s) => text[label] = s,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (save != true) return;
  double? number(String s) {
    final v = double.tryParse(s.trim());
    return v != null && v.isFinite && v >= 0 ? v : null;
  }

  store.setRates(c, {for (final e in text.entries) e.key: ?number(e.value)});
}

/// What adding a card would earn in a year beyond the user's cards, after its
/// fee. Only cards that come out ahead, best first.
List<(Offer, double)> suggest(
  List<Offer> offers,
  List<CreditCard> mine,
  Map<String, double> monthly,
) {
  final out = <(Offer, double)>[];
  for (final o in offers) {
    if (mine.any((c) => owns(c, o))) continue;
    var gain = -o.fee;
    for (final category in spendLabels.keys) {
      final yearly = (monthly[category] ?? 0) * 12;
      final own = ownRate(mine, category);
      final rate = o.rates[category] ?? o.rates['other']!;
      final counted = min(yearly, rate.cap ?? yearly);
      // Above a cap, spend on whichever is better: the new card's base rate
      // or a card already held.
      gain +=
          (counted * max(rate.rate - own, 0) +
              (yearly - counted) * max(o.rates['other']!.rate - own, 0)) /
          100;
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
    final (date, list) = await loadOffers();
    if (!mounted) return;
    setState(() {
      checked = date;
      offers = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = offers;
    final found = all == null
        ? <(Offer, double)>[]
        : suggest(all, widget.store.cards, monthly).take(5).toList();
    final entered = monthly.values.any((v) => v > 0);
    final unrated = [
      for (final c in widget.store.cards)
        if (!hasRates(c)) c,
    ];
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
              else if (unrated.isNotEmpty) ...[
                const Text(
                  'First, tell us what your cards earn, so the comparison is '
                  'fair.',
                ),
                for (final c in unrated)
                  TextButton(
                    onPressed: () async {
                      await editRates(context, widget.store, c);
                      if (mounted) setState(() {});
                    },
                    child: Text('Set rates for ${c.name}'),
                  ),
              ] else if (!entered)
                const Text('Enter your spending to see suggestions.')
              else if (found.isEmpty)
                const Text('Your cards already do as well as any we compare.')
              else
                for (final (offer, gain) in found) _tile(offer, gain),
              const SizedBox(height: 16),
              Text(
                'Estimates, not financial advice. Points and miles count as '
                '1 cent each. Welcome offers, credits and approval are not '
                'included, nor are rotating or travel-portal rates. '
                '${all?.length ?? 0} cards compared (no business, airline, '
                'hotel or store cards), rates checked '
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
