import 'models.dart';

/// Brings a user's card up to date with the card list. What the user logged,
/// added or typed stays.
CreditCard updatedCard(CreditCard mine, CreditCard latest, DateTime now) {
  final fresh = {for (final b in latest.benefits) b.id: b};
  final benefits = <Benefit>[];
  for (final old in mine.benefits) {
    final b = fresh.remove(old.id);
    if (b != null) {
      benefits.add(Benefit.fromJson(b.toJson()..['used'] = old.used));
    } else if (old.listed && !old.ended(now)) {
      // Dropped by the bank. Ended rather than deleted, to keep its history.
      final yesterday = day(now.year, now.month, now.day - 1);
      benefits.add(
        Benefit.fromJson(
          old.toJson()
            ..['until'] = yesterday.toIso8601String().substring(0, 10),
        ),
      );
    } else {
      benefits.add(old);
    }
  }
  benefits.addAll([for (final b in fresh.values) Benefit.fromJson(b.toJson())]);
  return CreditCard(
    id: mine.id,
    name: mine.name,
    fee: latest.fee,
    opened: mine.opened,
    color: mine.color,
    ownRates: mine.ownRates,
    rates: {...mine.ownRates ? mine.rates : latest.rates},
    benefits: benefits,
  );
}
