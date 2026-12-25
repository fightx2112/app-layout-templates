import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'store.dart';

/// Create this as a non-consumable in App Store Connect and Play Console.
const fullUnlockId = 'full_unlock';

/// The one-time purchase. There is no subscription.
class Purchases extends ChangeNotifier {
  Purchases(this._store);
  final Store _store;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? product;
  String? error;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  Future<void> start() async {
    if (!_supported) return;
    final iap = InAppPurchase.instance;
    _sub = iap.purchaseStream.listen(_handle);
    try {
      if (!await iap.isAvailable()) return;
      final res = await iap.queryProductDetails({fullUnlockId});
      product = res.productDetails.firstOrNull;
      notifyListeners();
    } catch (e) {
      _fail('The store is not reachable right now.');
    }
  }

  Future<void> buy() async {
    final p = product;
    if (p == null) return _fail('The store is not available on this device.');
    try {
      await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: p),
      );
    } catch (e) {
      _fail('The purchase could not start.');
    }
  }

  Future<void> restore() async {
    if (!_supported) return _fail('The store is not available on this device.');
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (e) {
      _fail('Could not restore purchases.');
    }
  }

  Future<void> _handle(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID == fullUnlockId &&
          (p.status == PurchaseStatus.purchased ||
              p.status == PurchaseStatus.restored)) {
        _store.unlock();
      }
      if (p.status == PurchaseStatus.error) _fail('The purchase failed.');
      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
  }

  void _fail(String message) {
    error = message;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
