import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'theme.dart';

const freeCardLimit = 2;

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

  void addBenefit(CreditCard c, Benefit b) {
    c.benefits.add(b);
    _save();
  }

  /// Adds [amount] to the current window, never past the benefit's value.
  void logUse(CreditCard c, Benefit b, double amount) {
    if (!(amount > 0)) return;
    final total = c.used(b, now()) + amount;
    b.used[c.window(b, now()).key] = total > b.amount ? b.amount : total;
    _save();
  }

  void resetUse(CreditCard c, Benefit b) {
    b.used.remove(c.window(b, now()).key);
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
