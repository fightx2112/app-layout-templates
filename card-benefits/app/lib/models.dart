/// Pure data and date rules. No Flutter imports, so it is easy to test.
library;

enum Period {
  monthly(1, 'Monthly'),
  quarterly(3, 'Quarterly'),
  semiannual(6, 'Twice a year'),
  annual(12, 'Yearly');

  const Period(this.months, this.label);
  final int months;
  final String label;
}

/// UTC dates, so day counts are not thrown off by daylight saving.
DateTime day(int y, int m, [int d = 1]) => DateTime.utc(y, m, d);

/// [d] of the month, pulled back to the month's last day if it is too short.
DateTime _clamped(int y, int m, int d) {
  final last = day(y, m + 1, 0).day;
  return day(y, m, d > last ? last : d);
}

class Window {
  const Window(this.start, this.next);
  final DateTime start;

  /// First day of the following window.
  final DateTime next;

  DateTime get lastDay => next.subtract(const Duration(days: 1));
  int daysLeft(DateTime now) =>
      lastDay.difference(day(now.year, now.month, now.day)).inDays;
  String get key => start.toIso8601String().substring(0, 10);
}

/// The window containing [now]. With no [anniversary] the periods follow the
/// calendar; otherwise they count from the card's opening date.
Window windowFor(Period p, DateTime now, {DateTime? anniversary}) {
  final today = day(now.year, now.month, now.day);
  final anchorMonth = anniversary?.month ?? 1;
  final anchorDay = anniversary?.day ?? 1;
  DateTime at(int index) {
    final m = anchorMonth + index * p.months;
    final first = day(today.year - 1, m);
    return _clamped(first.year, first.month, anchorDay);
  }

  var i = 0;
  while (!at(i + 1).isAfter(today)) {
    i++;
  }
  return Window(at(i), at(i + 1));
}

class Benefit {
  Benefit({
    required this.id,
    required this.name,
    required this.amount,
    required this.period,
    this.cardYear = false,
    this.category,
    this.note,
    this.until,
    this.listed = false,
    this.where = const [],
    Map<String, double>? used,
  }) : used = used ?? {};

  final String id;
  final String name;
  final double amount;
  final Period period;

  /// Resets on the card anniversary instead of the calendar.
  final bool cardYear;

  /// The kind of place where it can be used, if it is tied to one.
  final String? category;

  /// Comes from the card list, so updates may change it.
  final bool listed;

  /// Conditions the user should know.
  final String? note;

  /// Last day of a limited-time benefit, as yyyy-mm-dd.
  final String? until;

  bool ended(DateTime now) {
    final last = DateTime.tryParse(until ?? '');
    return last != null &&
        day(
          now.year,
          now.month,
          now.day,
        ).isAfter(day(last.year, last.month, last.day));
  }

  final List<String> where;
  final Map<String, double> used;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'period': period.name,
    'cardYear': cardYear,
    'category': category,
    'note': note,
    'until': until,
    'listed': listed,
    'where': where,
    'used': used,
  };

  factory Benefit.fromJson(Map<String, dynamic> j) => Benefit(
    id: j['id'] as String,
    name: j['name'] as String,
    amount: (j['amount'] as num).toDouble(),
    period: Period.values.byName(j['period'] as String),
    cardYear: j['cardYear'] as bool? ?? false,
    category: j['category'] as String?,
    note: j['note'] as String?,
    until: j['until'] as String?,
    listed: j['listed'] as bool? ?? false,
    where: [...(j['where'] as List? ?? const []).cast<String>()],
    used: (j['used'] as Map? ?? const {}).map(
      (k, v) => MapEntry(k as String, (v as num).toDouble()),
    ),
  );
}

class CreditCard {
  CreditCard({
    required this.id,
    required this.name,
    required this.fee,
    this.opened,
    this.color = 'black',
    this.ownRates = false,
    Map<String, double>? rates,
    List<Benefit>? benefits,
  }) : rates = rates ?? {},
       benefits = benefits ?? [];

  final String id;
  final String name;
  final double fee;

  /// A key of `tileColors`.
  String color;

  /// Card opening date, needed for benefits that reset on the anniversary.
  DateTime? opened;
  final Map<String, double> rates;

  /// The user changed the rates, so updates leave them alone.
  bool ownRates;
  final List<Benefit> benefits;

  Window window(Benefit b, DateTime now) =>
      windowFor(b.period, now, anniversary: b.cardYear ? opened : null);

  double used(Benefit b, DateTime now) => b.used[window(b, now).key] ?? 0;

  double left(Benefit b, DateTime now) {
    final l = b.amount - used(b, now);
    return l > 0 ? l : 0;
  }

  /// Credits used in windows that started this calendar year.
  double usedThisYear(DateTime now) => benefits
      .expand((b) => b.used.entries)
      .where((e) => e.key.startsWith('${now.year}-'))
      .fold(0, (sum, e) => sum + e.value);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'fee': fee,
    'opened': opened?.toIso8601String(),
    'color': color,
    'rates': rates,
    'ownRates': ownRates,
    'benefits': [for (final b in benefits) b.toJson()],
  };

  factory CreditCard.fromJson(Map<String, dynamic> j) => CreditCard(
    id: j['id'] as String,
    name: j['name'] as String,
    fee: (j['fee'] as num).toDouble(),
    opened: DateTime.tryParse(j['opened'] as String? ?? ''),
    color: j['color'] as String? ?? 'black',
    ownRates: j['ownRates'] as bool? ?? false,
    rates: (j['rates'] as Map? ?? const {}).map(
      (k, v) => MapEntry(k as String, (v as num).toDouble()),
    ),
    benefits: [
      for (final b in j['benefits'] as List? ?? const [])
        Benefit.fromJson((b as Map).cast<String, dynamic>()),
    ],
  );
}

/// One benefit with what is left of it today.
class Due {
  Due(this.card, this.benefit, DateTime now)
    : window = card.window(benefit, now),
      left = card.left(benefit, now),
      daysLeft = card.window(benefit, now).daysLeft(now);
  final CreditCard card;
  final Benefit benefit;
  final Window window;
  final double left;
  final int daysLeft;
}

/// Unused first by deadline then value; used-up ones last.
List<Due> dueList(List<CreditCard> cards, DateTime now) {
  final all = [
    for (final c in cards)
      for (final b in c.benefits)
        if (!b.ended(now)) Due(c, b, now),
  ];
  all.sort((a, b) {
    if ((a.left > 0) != (b.left > 0)) return a.left > 0 ? -1 : 1;
    if (a.daysLeft != b.daysLeft) return a.daysLeft - b.daysLeft;
    return b.left.compareTo(a.left);
  });
  return all;
}

/// The card's multiplier for a category, else its "Everything" rate, else 0.
double rateFor(CreditCard c, String category) {
  double find(String key) {
    for (final e in c.rates.entries) {
      if (e.key.toLowerCase() == key) return e.value;
    }
    return 0;
  }

  final r = find(category.toLowerCase());
  return r > 0 ? r : find('everything');
}

/// Best card per category.
Map<String, (CreditCard, double)> bestByCategory(List<CreditCard> cards) {
  final labels = <String, String>{
    for (final c in cards)
      for (final k in c.rates.keys) k.toLowerCase(): k,
  };
  return {
    for (final label in labels.values)
      label: cards
          .map((c) => (c, rateFor(c, label)))
          .reduce((a, b) => b.$2 > a.$2 ? b : a),
  };
}
