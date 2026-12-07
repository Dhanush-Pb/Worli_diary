import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../../core/models/models.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/ist_time.dart';

class ConsumerController extends GetxController {
  final db = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final user = <String, dynamic>{}.obs;
  final products = <Product>[].obs;
  final sub = Rxn<Subscription>();
  final txns = <WalletTxn>[].obs;
  final deliveries = <Delivery>[].obs;
  final offers = <Offer>[].obs;
  final settings = <String, dynamic>{'cutoffHour': 20, 'cutoffMinute': 0}.obs;
  final _streams = <StreamSubscription>[];
  late final Razorpay _rz;

  @override
  void onInit() {
    super.onInit();
    _streams.addAll([
      db.doc('users/$uid').snapshots().listen((s) => user.assignAll(s.data() ?? {})),
      db.collection('products').where('active', isEqualTo: true).snapshots().listen(
          (s) => products.assignAll(s.docs.map((d) => Product.from(d.id, d.data())))),
      db.doc('subscriptions/$uid').snapshots().listen(
          (s) => sub.value = s.exists ? Subscription.from(s.data()!) : null),
      db.collection('wallet_txns').where('uid', isEqualTo: uid).snapshots().listen((s) {
        final l = s.docs.map((d) => WalletTxn.from(d.data())).toList()
          ..sort((a, b) => b.ts.compareTo(a.ts));
        txns.assignAll(l);
      }),
      db.collection('deliveries').where('customerId', isEqualTo: uid).snapshots().listen(
          (s) => deliveries.assignAll(s.docs.map((d) => Delivery.from(d.id, d.data())))),
      db.collection('offers').where('active', isEqualTo: true).snapshots().listen(
          (s) => offers.assignAll(s.docs.map((d) => Offer.from(d.id, d.data())))),
      db.doc('settings/app').snapshots().listen((s) {
        if (s.exists) settings.assignAll(s.data()!);
      }),
    ]);
    _rz = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaid)
      ..on(Razorpay.EVENT_PAYMENT_ERROR,
          (PaymentFailureResponse r) => Get.snackbar('Payment failed', r.message ?? 'Cancelled'));
  }

  @override
  void onClose() {
    for (final s in _streams) {
      s.cancel();
    }
    _rz.clear();
    super.onClose();
  }

  double get balance => ((user['walletBalance'] ?? 0) as num).toDouble();
  int get streak => ((user['streak'] ?? 0) as num).toInt();
  List<String> get badges => List<String>.from((user['badges'] ?? []).map((e) => '$e'));
  Product? productById(String id) => products.firstWhereOrNull((p) => p.id == id);

  double get dailyCost {
    final s = sub.value;
    final p = s == null ? null : productById(s.productId);
    return (s == null || p == null) ? 0 : s.qty * p.price;
  }

  int get _ch => (settings['cutoffHour'] as num).toInt();
  int get _cm => (settings['cutoffMinute'] as num).toInt();
  bool get lowBalance => sub.value != null && balance < dailyCost * 2;
  bool get pastCutoff => Ist.isPast(_ch, _cm);
  String get cutoffText =>
      '${_ch > 12 ? _ch - 12 : _ch}:${_cm.toString().padLeft(2, '0')} ${_ch >= 12 ? 'PM' : 'AM'}';
  String get cutoffNote => pastCutoff
      ? 'It is past the $cutoffText cutoff, so changes apply from the day after tomorrow (${Ist.pretty(Ist.dayAfter())}).'
      : 'Changes made before $cutoffText apply from tomorrow (${Ist.pretty(Ist.tomorrow())}).';

  /// Previews only. The server re-validates every offer.
  Offer? get bonusOffer => offers.firstWhereOrNull((o) => o.type == 'recharge_bonus');
  Offer? get firstWeekOffer => offers.firstWhereOrNull((o) => o.type == 'first_week');
  double bonusFor(double amount) {
    final o = bonusOffer;
    return (o != null && amount >= o.minRecharge) ? o.value : 0;
  }

  Future<void> saveSubscription(String productId, int qty, String freq, List<int> days, String start) =>
      guarded(() => Api.call('upsertSubscription',
          {'productId': productId, 'qty': qty, 'frequency': freq, 'weekdays': days, 'startDate': start}));
  Future<void> skipTomorrow() => guarded(() => Api.call('skipTomorrow'));
  Future<void> pause(String from, String to) =>
      guarded(() => Api.call('pauseSubscription', {'from': from, 'to': to}));
  Future<void> resume() => guarded(() => Api.call('pauseSubscription', {'from': null, 'to': null}));
  Future<void> changeQty(int q) => guarded(() => Api.call('changeQuantity', {'qty': q}));
  Future<void> addOn(String productId) =>
      guarded(() => Api.call('addOnTomorrow', {'productId': productId, 'qty': 1}));
  Future<void> saveProfile(String name, String address, String instr) => guarded(
      () => Api.call('saveProfile', {'name': name, 'address': address, 'instructions': instr}),
      ok: 'Saved');

  Future<void> recharge(double amount) async {
    try {
      final o = await Api.call('createRazorpayOrder', {'amount': amount});
      _rz.open({
        'key': o['keyId'],
        'amount': o['amountPaise'],
        'order_id': o['orderId'],
        'name': 'Worli Dairy',
        'prefill': {'contact': user['phone'] ?? ''},
        'theme': {'color': '#2563A8'},
      });
    } catch (e) {
      Get.snackbar('Could not start payment', '$e');
    }
  }

  void _onPaid(PaymentSuccessResponse r) => guarded(() => Api.call('verifyRazorpayPayment',
      {'orderId': r.orderId, 'paymentId': r.paymentId, 'signature': r.signature}));
}
