import 'dart:async';

import 'package:flutter/foundation.dart';

import '../providers/auth_provider.dart';

/// Product ids. Create these in Google Play Console and App Store Connect
/// when paid purchases are switched on.
class ProductIds {
  ProductIds._();
  static const monthly = 'premium_monthly'; // subscription
  static const yearly = 'premium_yearly'; // subscription (3-day free trial offer)
  static const credits5 = 'credits_5'; // consumable
  static const credits15 = 'credits_15';
  static const credits40 = 'credits_40';
  static const cvStandard = 'cv_review_standard'; // consumable
  static const cvExpress = 'cv_review_express';

  static const subscriptions = {monthly, yearly};
  static const creditPacks = {credits5, credits15, credits40};
  static const cvReviews = {cvStandard, cvExpress};
  static const all = {...subscriptions, ...creditPacks, ...cvReviews};

  static int creditsOf(String id) =>
      id == credits5 ? 5 : (id == credits15 ? 15 : (id == credits40 ? 40 : 0));
}

/// Billing is switched OFF while the app uses the free setup: the
/// `in_app_purchase` and `cloud_functions` packages are not installed, and
/// purchases need a paid Play developer account plus the Cloud Function
/// `verifyPurchase` (paid Firebase plan).
///
/// This class keeps the same public API, so the paywall and other screens keep
/// compiling; every purchase action just shows a friendly message.
/// To turn billing back on, add `in_app_purchase`, `in_app_purchase_android` and
/// `cloud_functions` to pubspec.yaml and restore the full implementation.
class BillingService extends ChangeNotifier {
  BillingService(this._auth);

  // ignore: unused_field
  final AuthProvider _auth;

  bool available = false;
  bool loading = false;
  bool purchasing = false;
  String? message;
  bool messageIsError = false;

  /// Store products (always empty while billing is off).
  Map<String, dynamic> products = {};

  /// Called after a successful server verification ("subscription", "credits", "cv_review").
  void Function(String type)? onVerified;

  static const String _offText = 'Purchases are not available yet.';

  Future<void> init() async {
    available = false;
    loading = false;
    notifyListeners();
  }

  Future<void> loadProducts() async {
    loading = false;
    notifyListeners();
  }

  /// Local price from the store. Empty while billing is off.
  String priceOf(String id) => '';

  void _setMessage(String text, {bool error = false}) {
    message = text;
    messageIsError = error;
    purchasing = false;
    notifyListeners();
  }

  void clearMessage() {
    message = null;
    notifyListeners();
  }

  Future<void> buy(String productId, {String? cvUrl}) async {
    _setMessage(_offText);
  }

  Future<void> restore() async {
    _setMessage(_offText);
  }
}
