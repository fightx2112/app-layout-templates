import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'purchase.dart';
import 'reminders.dart';
import 'screens.dart';
import 'store.dart';
import 'welcome.dart';

Future<List<CreditCard>> loadCatalog() async => [
  for (final c
      in jsonDecode(await rootBundle.loadString('assets/catalog.json')) as List)
    CreditCard.fromJson((c as Map).cast<String, dynamic>()),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The wordmark font's licence has to travel with the app.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Jost',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final store = Store(await SharedPreferences.getInstance());
  final purchases = Purchases(store)..start();
  final reminders = Reminders();
  store.addListener(() => reminders.sync(store.cards, store.now()));
  reminders.sync(store.cards, store.now());
  runApp(App(store: store, purchases: purchases, catalog: await loadCatalog()));
}

class App extends StatelessWidget {
  const App({
    super.key,
    required this.store,
    required this.purchases,
    required this.catalog,
  });
  final Store store;
  final Purchases purchases;
  final List<CreditCard> catalog;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => MaterialApp(
      title: 'Credvo',
      debugShowCheckedModeBanner: false,
      theme: store.theme.data,
      home: store.welcomed
          ? HomeShell(store: store, purchases: purchases, catalog: catalog)
          : Welcome(onStart: store.finishWelcome),
    ),
  );
}
