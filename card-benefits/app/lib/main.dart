import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'models.dart';
import 'purchase.dart';
import 'reminders.dart';
import 'screens.dart';
import 'store.dart';
import 'welcome.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The wordmark font's licence has to travel with the app.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Jost',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final prefs = await SharedPreferences.getInstance();
  final store = Store(prefs);
  final purchases = Purchases(store)..start();
  final reminders = Reminders();
  store.addListener(() => reminders.sync(store.cards, store.now()));
  reminders.sync(store.cards, store.now());
  final latest = await loadLatest(prefs);
  // Before any screen holds a card, so none is left showing an old copy.
  store.applyCatalog(latest.cards);
  // For trying paid features on your own phone. Never pass it to a release.
  if (const bool.fromEnvironment('TEST_UNLOCK')) store.unlock();
  runApp(App(store: store, purchases: purchases, catalog: latest.cards));
  // Picked up at the next start.
  unawaited(refreshCatalog(prefs, latest.version));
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
