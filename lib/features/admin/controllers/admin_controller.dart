import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../../../core/models/models.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/ist_time.dart';

class AdminController extends GetxController {
  final db = FirebaseFirestore.instance;
  final products = <Product>[].obs;
  final customers = <Map<String, dynamic>>[].obs;
  final riders = <Map<String, dynamic>>[].obs;
  final subs = <String, Subscription>{}.obs;
  final todayList = <Delivery>[].obs;
  final tomorrowList = <Delivery>[].obs;
  final offers = <Offer>[].obs;
  final settings = <String, dynamic>{'cutoffHour': 20, 'cutoffMinute': 0, 'lockoutHour': 7, 'lockoutMinute': 0}.obs;
  final _streams = <StreamSubscription>[];

  @override
  void onInit() {
    super.onInit();
    _streams.addAll([
      db.collection('products').snapshots().listen((s) => products.assignAll(s.docs.map((d) => Product.from(d.id, d.data())))),
      db.collection('users').where('role', isEqualTo: 'consumer').snapshots().listen(
          (s) => customers.assignAll(s.docs.map((d) => {...d.data(), 'id': d.id}))),
      db.collection('users').where('role', isEqualTo: 'rider').snapshots().listen(
          (s) => riders.assignAll(s.docs.map((d) => {...d.data(), 'id': d.id}))),
      db.collection('subscriptions').snapshots().listen((s) =>
          subs.assignAll({for (final d in s.docs) d.id: Subscription.from(d.data())})),
      db.collection('deliveries').where('date', isEqualTo: Ist.today()).snapshots().listen(
          (s) => todayList.assignAll(s.docs.map((d) => Delivery.from(d.id, d.data())))),
      db.collection('deliveries').where('date', isEqualTo: Ist.tomorrow()).snapshots().listen(
          (s) => tomorrowList.assignAll(s.docs.map((d) => Delivery.from(d.id, d.data())))),
      db.collection('offers').snapshots().listen((s) => offers.assignAll(s.docs.map((d) => Offer.from(d.id, d.data())))),
      db.doc('settings/app').snapshots().listen((s) {
        if (s.exists) settings.assignAll(s.data()!);
      }),
    ]);
  }

  @override
  void onClose() {
    for (final s in _streams) {
      s.cancel();
    }
    super.onClose();
  }

  bool get demandLocked => Ist.isPast((settings['cutoffHour'] as num).toInt(), (settings['cutoffMinute'] as num).toInt());

  /// Procurement sheet: total quantity per product for tomorrow (skipped stops excluded).
  Map<String, int> get demand {
    final m = <String, int>{};
    for (final d in tomorrowList.where((d) => d.status != 'skipped')) {
      for (final i in d.items) {
        m[i['name']] = (m[i['name']] ?? 0) + (i['qty'] as int);
      }
    }
    return m;
  }

  Future<void> saveProduct(Map<String, dynamic> p) => guarded(() => Api.call('saveProduct', p), ok: 'Product saved');
  Future<void> adjustWallet(String uid, double amt, String reason) =>
      guarded(() => Api.call('adminAdjustWallet', {'uid': uid, 'amount': amt, 'reason': reason}), ok: 'Wallet updated');
  Future<void> addRider(String name, String phone) =>
      guarded(() => Api.call('addRider', {'name': name, 'phone': phone}), ok: 'Rider added');
  Future<void> assignRider(String customerId, String? riderId) =>
      guarded(() => Api.call('assignRider', {'customerId': customerId, 'riderId': riderId}), ok: 'Route updated');
  Future<void> saveOffer(Map<String, dynamic> o) => guarded(() => Api.call('saveOffer', o), ok: 'Offer saved');
  Future<void> saveSettings(Map<String, dynamic> s) => guarded(() => Api.call('saveSettings', s), ok: 'Settings saved');
}
