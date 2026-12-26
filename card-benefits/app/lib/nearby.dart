import 'models.dart';

/// Place types the app can match. They are also the reward category names.
const placeCategories = ['Dining', 'Groceries', 'Gas', 'Travel'];

class Place {
  const Place(this.name, this.category, this.miles);
  final String name;
  final String category;
  final double miles;
}

/// Where places come from. A live, location-based source replaces
/// [SamplePlaces] later.
abstract class PlaceSource {
  Future<List<Place>> nearby();
  bool get isSample;
}

/// Made-up places.
class SamplePlaces implements PlaceSource {
  const SamplePlaces();

  @override
  bool get isSample => true;

  @override
  Future<List<Place>> nearby() async => const [
    Place('Olive & Ember', 'Dining', 0.1),
    Place('Northside Market', 'Groceries', 0.4),
    Place('Corner Fuel', 'Gas', 0.6),
    Place('Grand Station Hotel', 'Travel', 0.9),
  ];
}

class PlaceAdvice {
  const PlaceAdvice({this.credit, this.best, this.rate = 0});

  /// An unused credit that works at this kind of place.
  final Due? credit;

  /// The card with the highest multiplier here.
  final CreditCard? best;
  final double rate;
}

/// Unused credits come first, the one ending soonest; the multiplier is
/// reported alongside, since the two may point to different cards.
PlaceAdvice adviseFor(String category, List<CreditCard> cards, DateTime now) {
  final want = category.toLowerCase();
  final credit = dueList(cards, now)
      .where((d) => d.left > 0 && d.benefit.category?.toLowerCase() == want)
      .firstOrNull;
  CreditCard? best;
  var rate = 0.0;
  for (final c in cards) {
    final r = rateFor(c, category);
    if (r > rate) {
      best = c;
      rate = r;
    }
  }
  return PlaceAdvice(credit: credit, best: best, rate: rate);
}
