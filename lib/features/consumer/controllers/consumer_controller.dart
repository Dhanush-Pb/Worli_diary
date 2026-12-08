import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:uuid/uuid.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/api_service.dart';
import 'package:worli_dairy/core/services/auth_service.dart';
import 'package:worli_dairy/core/services/ist_time.dart';

class ConsumerController extends GetxController {
  final FirebaseFirestore db = FirebaseFirestore.instance;

  /// The logged-in customer (mock OTP login).
  String get uid => AuthService.uid ?? '';

  final user = <String, dynamic>{}.obs;
  final products = <Product>[].obs;
  final sub = Rxn<Subscription>();
  final txns = <WalletTxn>[].obs;
  final deliveries = <Delivery>[].obs;
  final offers = <Offer>[].obs;
  final skipDates = <String>{}.obs; // dates the customer skipped

  final settings = <String, dynamic>{
    'cutoffHour': 20,
    'cutoffMinute': 0,
  }.obs;

  final isLoading = true.obs;
  final addingProducts = <String>{}.obs;

  final List<StreamSubscription> _streams = [];
  late final Razorpay _razorpay;
  bool _paying = false;

  // Streak milestones (the server pays the rewards).
  static const milestones = [7, 30, 90];

  @override
  void onInit() {
    super.onInit();
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaid)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _onPayError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
    _listenToFirestore();
  }

  void _listenToFirestore() {
    _streams.add(
      db.collection('products').where('active', isEqualTo: true).snapshots().listen((s) {
        products.assignAll(s.docs.map((d) => Product.from(d.id, d.data())).toList());
        isLoading.value = false;
      }, onError: (_) => isLoading.value = false),
    );

    _streams.add(
      db.collection('users').doc(uid).snapshots().listen((s) {
        user.value = s.data() ?? {};
      }),
    );

    _streams.add(
      db.collection('subscriptions').doc(uid).snapshots().listen((s) {
        sub.value = s.exists && s.data() != null ? Subscription.from(s.data()!) : null;
      }),
    );

    _streams.add(
      db.collection('wallet_txns').where('uid', isEqualTo: uid).snapshots().listen((s) {
        final list = s.docs.map((d) => WalletTxn.from(d.data(), id: d.id)).toList();
        list.sort((a, b) => (b.timestamp ?? DateTime(2000)).compareTo(a.timestamp ?? DateTime(2000)));
        txns.assignAll(list);
      }),
    );

    _streams.add(
      db.collection('deliveries').where('customerId', isEqualTo: uid).snapshots().listen((s) {
        final list = s.docs.map((d) => Delivery.from(d.id, d.data())).toList();
        list.sort((a, b) => b.date.compareTo(a.date));
        deliveries.assignAll(list);
      }),
    );

    _streams.add(
      db.collection('subscription_skips').where('customerId', isEqualTo: uid).snapshots().listen((s) {
        skipDates.assignAll(s.docs.map((d) => d.data()['date'].toString()));
      }),
    );

    _streams.add(
      db.collection('offers').where('active', isEqualTo: true).snapshots().listen((s) {
        offers.assignAll(s.docs.map((d) => Offer.from(d.id, d.data())).toList());
      }),
    );

    _streams.add(
      db.collection('settings').doc('app').snapshots().listen((s) {
        if (s.exists) settings.assignAll(s.data() ?? {});
      }),
    );
  }

  // ---------------------------------------------------------------
  // Read-only helpers for the screens
  // ---------------------------------------------------------------

  double get balance => (user['walletBalance'] as num?)?.toDouble() ?? 0;
  int get streak => (user['streak'] as num?)?.toInt() ?? 0;
  List<String> get badges => List<String>.from(user['badges'] ?? []);
  String get userName => user['name']?.toString() ?? '';

  /// Next streak milestone and how far along the customer is (0..1).
  int get nextMilestone =>
      milestones.firstWhere((m) => m > streak, orElse: () => milestones.last);
  double get milestoneProgress => (streak / nextMilestone).clamp(0.0, 1.0);

  Product? productById(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  Product? get subscribedProduct {
    final id = sub.value?.productId;
    return id == null ? null : productById(id);
  }

  double get dailyCost {
    final s = sub.value;
    final p = subscribedProduct;
    if (s == null || p == null) return 0;
    return p.price * s.qty;
  }

  /// How many deliveries the wallet still covers.
  int get deliveriesCovered => dailyCost <= 0 ? 0 : (balance / dailyCost).floor();

  bool get lowBalance => dailyCost > 0 && balance < dailyCost * 2;

  int get _cutoffHour => (settings['cutoffHour'] as num?)?.toInt() ?? 20;
  int get _cutoffMinute => (settings['cutoffMinute'] as num?)?.toInt() ?? 0;

  bool get isAfterCutoff => Ist.isPast(_cutoffHour, _cutoffMinute);

  String get cutoffText =>
      DateFormatHelper.time(DateTime(2020, 1, 1, _cutoffHour, _cutoffMinute));

  String get effectiveDate => isAfterCutoff ? Ist.dayAfter() : Ist.tomorrow();

  String get cutoffNote => isAfterCutoff
      ? 'The $cutoffText cutoff has passed. Changes now apply from ${Ist.pretty(Ist.dayAfter())}.'
      : 'Changes made before $cutoffText apply from tomorrow.';

  /// Status of one calendar day: delivered / not_delivered / skipped /
  /// paused / pending, or null when nothing is planned.
  String? dayStatus(String date) {
    Delivery? d;
    for (final x in deliveries) {
      if (x.date == date) {
        d = x;
        break;
      }
    }
    if (d != null && (d.status == 'delivered' || d.status == 'not_delivered' || d.status == 'skipped')) {
      return d.status;
    }
    if (skipDates.contains(date)) return 'skipped';
    final s = sub.value;
    if (s != null && s.pausedFrom != null && s.pausedTo != null &&
        date.compareTo(s.pausedFrom!) >= 0 && date.compareTo(s.pausedTo!) <= 0) {
      return 'paused';
    }
    return d?.status;
  }

  // ---------------------------------------------------------------
  // Actions. The server applies the cutoff, prices, offers and wallet.
  // The phone only asks; it never decides.
  // ---------------------------------------------------------------

  Future<void> addOn(String productId) async {
    if (addingProducts.contains(productId)) return;
    addingProducts.add(productId);
    try {
      await guarded(() => Api.call('addOn', {
            'productId': productId,
            'requestId': const Uuid().v4(), // same tap retried = one add-on
          }));
    } finally {
      addingProducts.remove(productId);
    }
  }

  Future<void> saveSubscription({
    required String productId,
    required int quantity,
    required String frequency,
    List<int> weekdays = const [],
    String? startDate,
  }) =>
      guarded(() => Api.call('saveSubscription', {
            'productId': productId,
            'quantity': quantity,
            'frequency': frequency,
            'weekdays': weekdays,
            'startDate': startDate,
          }));

  Future<void> skipTomorrow() => guarded(() => Api.call('skipDelivery'));

  Future<void> updateQuantity(int quantity) {
    if (sub.value == null) return Future.value();
    return guarded(() => Api.call('changeQuantity', {'quantity': quantity}));
  }

  Future<void> pauseSubscription(String from, String to) =>
      guarded(() => Api.call('pauseSubscription', {'from': from, 'to': to}));

  Future<void> resumeSubscription() => guarded(() => Api.call('resumeSubscription'));

  // ---------------------------------------------------------------
  // Wallet recharge (Razorpay test mode)
  // 1) server creates the order 2) Razorpay checkout
  // 3) server verifies the signature and credits the wallet once
  // ---------------------------------------------------------------

  /// What the customer gets (amount + bonus). Shown BEFORE paying.
  Future<Map<String, dynamic>?> quoteRecharge(int amount) async {
    try {
      return await Api.call('quoteRecharge', {'amount': amount});
    } catch (_) {
      return null;
    }
  }

  Future<void> recharge(int rupees) async {
    if (_paying) return;
    _paying = true;
    try {
      final o = await Api.call('createRechargeOrder', {'amount': rupees});
      _razorpay.open({
        'key': o['keyId'],
        'order_id': o['orderId'],
        'amount': o['amountPaise'],
        'currency': 'INR',
        'name': 'Worli Dairy',
        'description': 'Wallet recharge',
        'prefill': {'contact': user['phone']?.toString() ?? ''},
      });
    } on FirebaseFunctionsException catch (e) {
      _paying = false;
      Get.snackbar('Recharge failed', e.message ?? e.code);
    } catch (e) {
      _paying = false;
      Get.snackbar('Recharge failed', e.toString());
    }
  }

  Future<void> _onPaid(PaymentSuccessResponse r) async {
    // Payment is already taken; only our verification may need a retry.
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        final res = await Api.call('verifyRecharge', {
          'orderId': r.orderId,
          'paymentId': r.paymentId,
          'signature': r.signature,
        });
        Get.snackbar('Wallet updated', res['message']?.toString() ?? 'Done');
        _paying = false;
        return;
      } on FirebaseFunctionsException catch (e) {
        if (e.code != 'unavailable' && e.code != 'deadline-exceeded') {
          Get.snackbar('Payment check failed', e.message ?? e.code);
          _paying = false;
          return;
        }
      } catch (_) {}
      await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
    }
    _paying = false;
    Get.snackbar('Still verifying', 'Payment received. Your wallet will update shortly.');
  }

  void _onPayError(PaymentFailureResponse r) {
    _paying = false;
    Get.snackbar('Payment not completed', r.message ?? 'Please try again.');
  }

  // ---------------------------------------------------------------
  // Profile (safe to write directly: no money involved)
  // ---------------------------------------------------------------

  Future<void> saveProfile(
    String name,
    String phone,
    String address, {
    String instructions = '',
  }) async {
    try {
      await db.collection('users').doc(uid).set({
        if (name.trim().isNotEmpty) 'name': name.trim(),
        if (phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (address.trim().isNotEmpty) 'address': address.trim(),
        'deliveryInstructions': instructions.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      Get.snackbar('Saved', 'Delivery profile updated.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  @override
  void onClose() {
    _razorpay.clear();
    for (final s in _streams) {
      s.cancel();
    }
    super.onClose();
  }
}

class DateFormatHelper {
  static String time(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
  }
}