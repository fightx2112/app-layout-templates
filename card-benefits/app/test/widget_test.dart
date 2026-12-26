import 'dart:convert';

import 'dart:ui';

import 'package:card_benefits/catalog.dart';
import 'package:card_benefits/main.dart';
import 'package:card_benefits/models.dart';
import 'package:card_benefits/nav_dock.dart';
import 'package:card_benefits/nearby.dart';
import 'package:card_benefits/purchase.dart';
import 'package:card_benefits/reminders.dart';
import 'package:card_benefits/screens.dart';
import 'package:card_benefits/store.dart';
import 'package:card_benefits/suggest.dart';
import 'package:card_benefits/theme.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final now = DateTime(2026, 12, 25);

CreditCard card([String id = 'a']) => CreditCard(
  id: id,
  name: 'Card $id',
  fee: 95,
  rates: {'Everything': 1},
  benefits: [
    Benefit(id: 'b', name: 'Travel credit', amount: 300, period: Period.annual),
  ],
);

Future<Store> newStore({bool welcomed = true}) async {
  SharedPreferences.setMockInitialValues({'welcomed': welcomed});
  return Store(await SharedPreferences.getInstance(), clock: () => now);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('calendar windows', () {
    expect(windowFor(Period.monthly, now).daysLeft(now), 6);
    expect(windowFor(Period.quarterly, now).key, '2026-10-01');
    expect(windowFor(Period.semiannual, now).key, '2026-07-01');
    expect(windowFor(Period.annual, DateTime(2027, 1, 1)).key, '2027-01-01');
  });

  test('card anniversary windows', () {
    final w = windowFor(Period.annual, now, anniversary: DateTime(2020, 3, 15));
    expect(w.key, '2026-03-15');
    expect(w.lastDay, day(2027, 3, 14));
    // Opened on the 31st: short months end on their last day.
    final m = windowFor(
      Period.monthly,
      DateTime(2027, 2, 28),
      anniversary: DateTime(2026, 1, 31),
    );
    expect(m.key, '2027-02-28');
    expect(m.lastDay, day(2027, 3, 30));
  });

  test('usage is capped and survives a reload', () async {
    final s = await newStore();
    s.addCard(card());
    final c = s.cards.single, b = c.benefits.single;
    s.logUse(c, b, 100);
    s.logUse(c, b, 500);
    expect(c.used(b, now), 300);
    final again = Store(
      await SharedPreferences.getInstance(),
      clock: () => now,
    );
    expect(again.cards.single.benefits.single.used.values.single, 300);
  });

  test('free version holds two cards', () async {
    final s = await newStore();
    expect(s.addCard(card('1')), isTrue);
    expect(s.addCard(card('2')), isTrue);
    expect(s.addCard(card('3')), isFalse);
    s.unlock();
    expect(s.addCard(card('3')), isTrue);
  });

  test('suggestions count caps, fees and the cards already held', () {
    final capped = Offer('Bank', 'Capped', 95, {
      'groceries': const Rate(6, cap: 6000),
      'other': const Rate(1),
    });
    final flat = Offer('Bank', 'Flat', 0, {'other': const Rate(2)});
    // 12,000 a year on groceries: 360 up to the cap, then 60, less the fee.
    final first = suggest([flat, capped], [], {'groceries': 1000});
    expect(first.map((s) => (s.$1.name, s.$2.round())), [
      ('Capped', 325),
      ('Flat', 240),
    ]);
    // A 2% card already held leaves only the capped card ahead.
    final held = CreditCard(
      id: 'x',
      name: 'Flat',
      fee: 0,
      rates: {'Everything': 2},
    );
    final more = suggest([flat, capped], [held], {'groceries': 1000});
    expect(more.single.$2.round(), 145); // 6000 at 4% more, less the fee
  });

  testWidgets('suggestions appear once spending is entered', (tester) async {
    final store = await newStore();
    await tester.pumpWidget(MaterialApp(home: SuggestScreen(store)));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('groceries')), '600');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('more a year').first,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(store.spend['groceries'], 600);
    expect(tester.takeException(), isNull);
  });

  test('nearby prefers an unused credit and reports the best rate', () {
    CreditCard make(String id, double rate, {bool credit = false}) =>
        CreditCard(
          id: id,
          name: id,
          fee: 0,
          rates: {'Dining': rate},
          benefits: [
            if (credit)
              Benefit(
                id: 'd',
                name: 'Dining credit',
                amount: 10,
                period: Period.monthly,
                category: 'Dining',
              ),
          ],
        );
    final a = make('a', 1, credit: true), b = make('b', 4);
    var s = adviseFor('Dining', [a, b], now);
    expect((s.credit?.card, s.best, s.rate), (a, b, 4));
    a.benefits.single.used['2026-12-01'] = 10;
    s = adviseFor('Dining', [a, b], now);
    expect((s.credit, s.best), (null, b));
    expect(adviseFor('Gas', [a, b], now).best, isNull);
  });

  testWidgets('nearby tab shows sample places', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final store = await newStore();
    store.addCard(card());
    await tester.pumpWidget(
      App(store: store, purchases: Purchases(store), catalog: const []),
    );
    await tester.tap(find.byTooltip('Nearby'));
    await tester.pumpAndSettle();
    expect(find.textContaining('made-up places'), findsOneWidget);
    expect(find.text('Olive & Ember'), findsOneWidget);
    expect(find.text('Pay with Card a'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('using every monthly credit is a sweep and builds a streak', () async {
    var clock = now;
    SharedPreferences.setMockInitialValues({});
    final s = Store(await SharedPreferences.getInstance(), clock: () => clock);
    Benefit monthly(String id) =>
        Benefit(id: id, name: id, amount: 10, period: Period.monthly);
    final c = CreditCard(
      id: 'c',
      name: 'c',
      fee: 0,
      benefits: [monthly('x'), monthly('y')],
    );
    s.addCard(c);
    final x = c.benefits[0], y = c.benefits[1];
    expect(s.logUse(c, x, 4), isNull);
    expect(s.logUse(c, x, 6), Win.benefit);
    expect(s.logUse(c, x, 1), isNull);
    expect(s.logUse(c, y, 10), Win.sweep);
    expect(s.streak, 1);
    clock = DateTime(clock.year, clock.month + 1, 5);
    expect((s.challenge, s.streak), ((0, 2), 1));
    s.logUse(c, x, 10);
    s.logUse(c, y, 10);
    expect(s.streak, 2);
    s.resetUse(c, y);
    expect(s.streak, 1);
    clock = DateTime(clock.year, clock.month + 2, 5);
    expect(s.streak, 0);
  });

  for (final paid in [true, false]) {
    testWidgets(
      'confetti is ${paid ? 'shown to paid' : 'not for free'} users',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(900, 900);
        addTearDown(tester.view.reset);
        final store = await newStore();
        if (paid) store.unlock();
        store.addCard(card());
        await tester.pumpWidget(
          App(store: store, purchases: Purchases(store), catalog: const []),
        );
        expect(
          find.textContaining('challenge'),
          paid && store.challenge.$2 > 0 ? findsOneWidget : findsNothing,
        );
        await tester.tap(find.text('Mark all used'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final shown = find.textContaining(RegExp('Nailed it!|Clean sweep!'));
        expect(shown, paid ? findsWidgets : findsNothing);
        await tester.pumpAndSettle();
        expect(find.text('Nailed it!'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('adding a card is celebrated for paid users', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final store = await newStore();
    store.unlock();
    await tester.pumpWidget(
      App(store: store, purchases: Purchases(store), catalog: [card()]),
    );
    await tester.tap(find.text('Add your first card'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a card'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Card a'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Card added!'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Card added!'), findsNothing);
    expect(store.cards, hasLength(1));
  });

  for (final size in const [Size(320, 568), Size(900, 700)]) {
    testWidgets('welcome page shows once at ${size.width}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final store = await newStore(welcomed: false);
      await tester.pumpWidget(
        App(store: store, purchases: Purchases(store), catalog: const []),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Get started'), 100);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to'), findsNothing);
      expect(find.text('Add your first card'), findsOneWidget);
      expect(Store(await SharedPreferences.getInstance()).welcomed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  test('a held card is recognised however its name is typed', () {
    Offer offer(String issuer, String name) =>
        Offer(issuer, name, 0, {'other': const Rate(1)});
    CreditCard held(String name) => CreditCard(id: name, name: name, fee: 0);
    final gold = offer('American Express', 'Gold Card');
    for (final name in ['Amex Gold', 'gold card', 'American Express Gold']) {
      expect(owns(held(name), gold), isTrue, reason: name);
    }
    expect(owns(held('Chase Gold'), gold), isFalse);
    expect(owns(held('Delta Gold'), gold), isFalse);
    expect(
      owns(
        held('Amex Platinum'),
        offer('American Express', 'The Platinum Card'),
      ),
      isTrue,
    );
    expect(
      owns(
        held('Discover it Cash Back'),
        offer('Discover', 'Discover it Cash Back'),
      ),
      isTrue,
    );
  });

  test('the data has the rates the review found missing', () async {
    final offers = (await loadLatest()).offers;
    Offer find(String name) => offers.firstWhere((o) => o.name == name);
    expect(find('Autograph').rates['dining']?.rate, 3);
    expect(find('Autograph').rates['gas']?.rate, 3);
    expect(find('Savor Student').rates['groceries']?.rate, 3);
    expect(find('Strata Elite').rates['dining']?.rate, 3);
    final connect = find('Altitude Connect').rates;
    expect((connect['travel']?.rate, connect['travel']?.cap), (4, null));
    expect((connect['gas']?.rate, connect['gas']?.cap), (4, 4000));
  });

  testWidgets('suggestions wait for the rates of held cards', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1400);
    addTearDown(tester.view.reset);
    final store = await newStore();
    store.addCard(CreditCard(id: 'm', name: 'Mine', fee: 0));
    store.setSpend({'other': 1000});
    await tester.pumpWidget(MaterialApp(home: SuggestScreen(store)));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('more a year'), findsNothing);
    await tester.tap(find.text('Set rates for Mine'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('rate-Everything')), '2');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.cards.single.rates, {'Everything': 2});
    expect(find.text('Set rates for Mine'), findsNothing);
    // Nothing compared beats 2% on everything.
    expect(find.textContaining('do as well'), findsOneWidget);
  });

  test('real cards carry their credits, split per period', () async {
    final catalog = (await loadLatest()).cards;
    expect(catalog, hasLength(31));
    final platinum = catalog.firstWhere(
      (c) => c.name == 'American Express The Platinum Card',
    );
    final resy = platinum.benefits.firstWhere((b) => b.name == 'Resy credit');
    expect((resy.amount, resy.period), (100, Period.quarterly));
    // Merchant-only credits are not offered at every restaurant.
    expect(
      catalog.expand((c) => c.benefits).where((b) => b.category == 'Dining'),
      isEmpty,
    );
    expect(CreditCard.fromJson(platinum.toJson()).benefits, isNotEmpty);
  });

  test('ended offers drop off and the opening date keeps logged use', () async {
    final s = await newStore();
    final old = Benefit(
      id: 'o',
      name: 'o',
      amount: 10,
      period: Period.monthly,
      until: '2026-11-30',
    );
    final travel = Benefit(
      id: 't',
      name: 't',
      amount: 300,
      period: Period.annual,
      cardYear: true,
    );
    final c = CreditCard(id: 'c', name: 'c', fee: 0, benefits: [old, travel]);
    s.addCard(c);
    expect(dueList(s.cards, now).map((d) => d.benefit.id), ['t']);
    expect(s.challenge, (0, 0));
    s.logUse(c, travel, 100);
    s.setOpened(c, DateTime(2024, 3, 15));
    expect(c.used(travel, now), 100);
    expect(c.window(travel, now).key, '2026-03-15');
  });

  String listing(int version, {double amount = 25, double rate = 3}) =>
      jsonEncode({
        'format': 1,
        'version': version,
        'checked': '2027-01-01',
        'offers': [],
        'cards': [
          {
            'id': 'x',
            'name': 'X',
            'fee': 95,
            'rates': {'Everything': rate},
            'benefits': [
              {
                'id': 'a',
                'name': 'A',
                'amount': amount,
                'period': 'monthly',
                'listed': true,
              },
            ],
          },
        ],
      });

  test('an update keeps usage, own credits and own rates', () async {
    final s = await newStore();
    Benefit b(String id, {bool listed = true}) => Benefit(
      id: id,
      name: id,
      amount: 10,
      period: Period.monthly,
      listed: listed,
    );
    s.addCard(
      CreditCard(
        id: 'x',
        name: 'X',
        fee: 0,
        rates: {'Everything': 1},
        benefits: [b('a'), b('gone'), b('mine', listed: false)],
      ),
    );
    final a = s.cards.single.benefits.first;
    s.logUse(s.cards.single, a, 4);
    s.applyCatalog(Catalog.parse(listing(1)).cards);
    var c = s.cards.single;
    expect((c.fee, c.rates['Everything']), (95, 3));
    final updated = c.benefits.firstWhere((b) => b.id == 'a');
    expect((updated.amount, c.used(updated, now)), (25, 4));
    expect(dueList(s.cards, now).map((d) => d.benefit.id).toSet(), {
      'a',
      'mine',
    });
    s.setRates(c, {'Everything': 2});
    s.applyCatalog(Catalog.parse(listing(2, rate: 5)).cards);
    c = s.cards.single;
    expect(c.rates, {'Everything': 2});
    expect(c.benefits, hasLength(3));
  });

  test('only a newer, readable card list is kept', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final shipped = await loadLatest(prefs);
    Future<bool> fetch(String body, {int status = 200, String? url}) =>
        refreshCatalog(
          prefs,
          shipped.version,
          url: url ?? 'https://example.com/c.json',
          client: MockClient((_) async => http.Response(body, status)),
        );
    final newer = listing(shipped.version + 1);
    expect(await fetch(listing(shipped.version)), isFalse);
    expect(await fetch('<html>'), isFalse);
    expect(await fetch(listing(shipped.version + 1, amount: -5)), isFalse);
    expect(await fetch(newer, status: 404), isFalse);
    expect(await fetch(newer, url: 'http://example.com/c.json'), isFalse);
    expect((await loadLatest(prefs)).version, shipped.version);
    expect(await fetch(newer), isTrue);
    expect((await loadLatest(prefs)).cards.single.name, 'X');
  });

  test('card color is saved', () async {
    final s = await newStore();
    s.addCard(card());
    s.setColor(s.cards.single, 'gold');
    final again = Store(
      await SharedPreferences.getInstance(),
      clock: () => now,
    );
    expect(again.cards.single.color, 'gold');
  });

  test('extra themes need the unlock', () async {
    final s = await newStore();
    expect(s.theme, AppTheme.blackGold);
    expect(s.setTheme(AppTheme.ivory), isFalse);
    s.unlock();
    expect(s.setTheme(AppTheme.ivory), isTrue);
    final again = Store(
      await SharedPreferences.getInstance(),
      clock: () => now,
    );
    expect(again.theme, AppTheme.ivory);
  });

  testWidgets('other icons are locked in the free version', (tester) async {
    final store = await newStore();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('credvo/app_icon'),
      (call) async => 'classic',
    );
    await tester.pumpWidget(
      App(store: store, purchases: Purchases(store), catalog: const []),
    );
    await tester.tap(find.byTooltip('Appearance'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Solid Gold'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Solid Gold'));
    await tester.pumpAndSettle();
    expect(find.byType(Paywall), findsOneWidget);
  });

  test('reminders: a week and a day before, none once used', () {
    final c = card();
    final early = planReminders([c], DateTime(2026, 12, 1));
    expect(early.map((r) => r.date), [day(2026, 12, 24), day(2026, 12, 30)]);
    c.benefits.single.used['2026-01-01'] = 300;
    expect(planReminders([c], DateTime(2026, 12, 1)), isEmpty);
  });

  for (final (name, size, hinge) in [
    ('phone', const Size(390, 844), null),
    ('unfolded', const Size(900, 700), null),
    (
      'unfolded with hinge',
      const Size(900, 700),
      const Rect.fromLTWH(440, 0, 20, 700),
    ),
  ]) {
    testWidgets('layout: $name', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      if (hinge != null) {
        tester.view.displayFeatures = [
          DisplayFeature(
            bounds: hinge,
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureFlat,
          ),
        ];
      }
      addTearDown(tester.view.reset);
      final store = await newStore();
      store.addCard(card());
      await tester.pumpWidget(
        App(store: store, purchases: Purchases(store), catalog: const []),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final wide = size.width >= 600;
      expect(tester.widget<NavDock>(find.byType(NavDock)).vertical, wide);
      expect(find.text('Log a purchase'), wide ? findsOneWidget : findsNothing);
      if (hinge != null) {
        expect(
          tester.getTopLeft(find.text('Log a purchase')).dx,
          greaterThan(hinge.right),
        );
      }
      if (!wide) {
        await tester.tap(find.text('Travel credit'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Mark all used'));
      await tester.pumpAndSettle();
      expect(
        store.cards.single.used(store.cards.single.benefits.single, now),
        300,
      );
    });
  }
}
