import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'sync.dart';
import 'theme.dart';

const freeCardLimit = 2;

/// What a logged purchase just completed.
enum Win { benefit, sweep }

/// The user's cards, kept on the device only.
class Store extends ChangeNotifier {
  Store(this._prefs, {DateTime Function()? clock})
    : now = clock ?? DateTime.now {
    try {
      final raw = _prefs.getString(_key);
      if (raw != null) {
        cards = [
          for (final c in jsonDecode(raw) as List)
            CreditCard.fromJson((c as Map).cast<String, dynamic>()),
        ];
      }
    } catch (e) {
      // Keep the unreadable data aside rather than overwrite it.
      _prefs.setString('$_key-unreadable', _prefs.getString(_key)!);
    }
    unlocked = _prefs.getBool(_unlockKey) ?? false;
    _theme =
        AppTheme.values.asNameMap()[_prefs.getString(_themeKey)] ??
        AppTheme.free;
  }

  static const _key = 'cards-v1';
  static const _unlockKey = 'unlocked';
  static const _themeKey = 'theme';

  final SharedPreferences _prefs;
  final DateTime Function() now;
  List<CreditCard> cards = [];
  bool unlocked = false;

  late AppTheme _theme;

  /// Extra themes come with the one-time unlock.
  AppTheme get theme => unlocked ? _theme : AppTheme.free;

  bool setTheme(AppTheme t) {
    if (!unlocked && t != AppTheme.free) return false;
    _theme = t;
    _prefs.setString(_themeKey, t.name);
    notifyListeners();
    return true;
  }

  /// Whether to skip the welcome page: it was seen, or cards already exist.
  bool get welcomed =>
      cards.isNotEmpty || (_prefs.getBool('welcomed') ?? false);

  void finishWelcome() {
    _prefs.setBool('welcomed', true);
    notifyListeners();
  }

  /// Monthly spending the user entered, used only for card suggestions.
  Map<String, double> get spend {
    try {
      final raw = jsonDecode(_prefs.getString('spend') ?? '{}') as Map;
      return raw.map((k, v) => MapEntry(k as String, (v as num).toDouble()));
    } catch (e) {
      return {};
    }
  }

  void setSpend(Map<String, double> monthly) =>
      _prefs.setString('spend', jsonEncode(monthly));

  /// Monthly credits used up this month, and how many there are.
  (int, int) get challenge {
    var done = 0, all = 0;
    for (final c in cards) {
      for (final b in c.benefits) {
        if (b.period != Period.monthly || b.ended(now())) continue;
        all++;
        if (c.used(b, now()) >= b.amount) done++;
      }
    }
    return (done, all);
  }

  static String _month(DateTime d) => d.toIso8601String().substring(0, 7);

  /// Months in which every monthly credit was used.
  Set<String> get _sweeps => {...?_prefs.getStringList('sweeps')};

  /// Sweeps in a row. An unfinished current month does not break the run.
  int get streak {
    final sweeps = _sweeps;
    final t = now();
    var back = sweeps.contains(_month(DateTime(t.year, t.month))) ? 0 : 1;
    var n = 0;
    while (sweeps.contains(_month(DateTime(t.year, t.month - back)))) {
      n++;
      back++;
    }
    return n;
  }

  bool get canAddCard => unlocked || cards.length < freeCardLimit;

  bool addCard(CreditCard c) {
    if (!canAddCard) return false;
    cards.add(c);
    _save();
    return true;
  }

  void removeCard(CreditCard c) {
    cards.remove(c);
    _save();
  }

  void setColor(CreditCard c, String color) {
    c.color = color;
    _save();
  }

  /// Card-year deadlines follow this date. Use already logged moves with them.
  void setOpened(CreditCard c, DateTime opened) {
    final logged = {
      for (final b in c.benefits)
        if (b.cardYear) b: b.used.remove(c.window(b, now()).key),
    };
    c.opened = opened;
    for (final e in logged.entries) {
      if (e.value != null) e.key.used[c.window(e.key, now()).key] = e.value!;
    }
    _save();
  }

  /// Applies the card list to the cards picked from it.
  void applyCatalog(List<CreditCard> catalog) {
    final latest = {for (final c in catalog) c.id: c};
    final before = jsonEncode([for (final c in cards) c.toJson()]);
    cards = [
      for (final c in cards)
        latest[c.id] == null ? c : updatedCard(c, latest[c.id]!, now()),
    ];
    if (jsonEncode([for (final c in cards) c.toJson()]) != before) _save();
  }

  void setRates(CreditCard c, Map<String, double> rates) {
    c.ownRates = true;
    c.rates
      ..clear()
      ..addAll(rates);
    _save();
  }

  void addBenefit(CreditCard c, Benefit b) {
    c.benefits.add(b);
    _save();
  }

  /// Adds [amount] to the current window, never past the benefit's value.
  /// Returns what this completed, if anything.
  Win? logUse(CreditCard c, Benefit b, double amount) {
    if (!(amount > 0)) return null;
    final before = c.used(b, now());
    final total = before + amount;
    b.used[c.window(b, now()).key] = total > b.amount ? b.amount : total;
    Win? win;
    if (before < b.amount && total >= b.amount) {
      win = Win.benefit;
      final (done, all) = challenge;
      if (b.period == Period.monthly && done == all) {
        win = Win.sweep;
        _prefs.setStringList('sweeps', [..._sweeps..add(_month(now()))]);
      }
    }
    _save();
    return win;
  }

  void resetUse(CreditCard c, Benefit b) {
    b.used.remove(c.window(b, now()).key);
    if (b.period == Period.monthly) {
      _prefs.setStringList('sweeps', [..._sweeps..remove(_month(now()))]);
    }
    _save();
  }

  void unlock() {
    unlocked = true;
    _prefs.setBool(_unlockKey, true);
    notifyListeners();
  }

  void _save() {
    _prefs.setString(_key, jsonEncode([for (final c in cards) c.toJson()]));
    notifyListeners();
  }
}
