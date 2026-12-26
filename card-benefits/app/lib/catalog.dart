import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'suggest.dart';

/// Where newer card lists are published. Set it when building, for example
/// `--dart-define=CATALOG_URL=https://example.com/catalog.json`. Without it
/// the app uses only the list it shipped with.
const catalogUrl = String.fromEnvironment('CATALOG_URL');

/// The layout of the file. Raise it for a change older apps cannot read; keep
/// publishing the old layout at the old address for them.
const catalogFormat = 1;

const _cacheKey = 'catalog';
const _maxBytes = 1000000;

class Catalog {
  const Catalog(this.version, this.checked, this.cards, this.offers);
  final int version;

  /// The date the rates were checked against the banks.
  final String checked;
  final List<CreditCard> cards;
  final List<Offer> offers;

  /// Throws if anything in [text] is missing or implausible, so a broken
  /// download can never replace a good list.
  factory Catalog.parse(String text) {
    final j = jsonDecode(text) as Map<String, dynamic>;
    if (j['format'] != catalogFormat) {
      throw const FormatException('unknown format');
    }
    final cards = [
      for (final c in j['cards'] as List)
        CreditCard.fromJson(c as Map<String, dynamic>),
    ];
    final offers = [
      for (final c in j['offers'] as List)
        Offer.fromJson(c as Map<String, dynamic>),
    ];
    bool sane(double v) => v.isFinite && v >= 0 && v <= 100000;
    if (cards.isEmpty ||
        !cards.every(
          (c) =>
              sane(c.fee) &&
              c.rates.values.every(sane) &&
              c.benefits.every((b) => sane(b.amount) && b.amount > 0),
        ) ||
        !offers.every((o) => sane(o.fee) && o.rates.containsKey('other'))) {
      throw const FormatException('implausible values');
    }
    return Catalog(j['version'] as int, j['checked'] as String, cards, offers);
  }
}

/// The newer of the list in the app and the last one downloaded.
Future<Catalog> loadLatest([SharedPreferences? prefs]) async {
  // Decoded here: loadString hands large files to another isolate, which adds
  // delay for a file this small.
  final bytes = await rootBundle.load('assets/catalog.json');
  final shipped = Catalog.parse(utf8.decode(Uint8List.sublistView(bytes)));
  final saved = (prefs ?? await SharedPreferences.getInstance()).getString(
    _cacheKey,
  );
  if (saved == null) return shipped;
  try {
    final downloaded = Catalog.parse(saved);
    return downloaded.version > shipped.version ? downloaded : shipped;
  } catch (e) {
    return shipped;
  }
}

/// Downloads the published list and keeps it for the next start if it is
/// newer than [current]. Sends nothing about the user. Failures are ignored:
/// the app already has a list.
Future<bool> refreshCatalog(
  SharedPreferences prefs,
  int current, {
  String url = catalogUrl,
  http.Client? client,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return false;
  final c = client ?? http.Client();
  try {
    final r = await c.get(uri).timeout(const Duration(seconds: 10));
    if (r.statusCode != 200 || r.bodyBytes.length > _maxBytes) return false;
    final text = utf8.decode(r.bodyBytes);
    if (Catalog.parse(text).version <= current) return false;
    return await prefs.setString(_cacheKey, text);
  } catch (e) {
    debugPrint('Card list not updated: $e');
    return false;
  } finally {
    if (client == null) c.close();
  }
}
