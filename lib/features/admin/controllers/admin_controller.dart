import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../../../core/models/models.dart';
import '../../../core/services/api_service.dart'; // for guarded()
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

  // ---- Direct Firestore writes (demo mode, no Cloud Functions) ----

  Future<void> saveProduct(Map<String, dynamic> p) => guarded(() async {
        final id = p['id'] as String?;
        final data = Map<String, dynamic>.from(p)..remove('id');
        final col = db.collection('products');
        if (id == null) {
          await col.add(data);
        } else {
          await col.doc(id).set(data, SetOptions(merge: true));
        }
        return null;
      }, ok: 'Product saved');

  Future<void> adjustWallet(String uid, double amt, String reason) => guarded(() async {
        final userRef = db.doc('users/$uid');
        final txnRef = db.collection('wallet_txns').doc();
        await db.runTransaction((t) async {
          t.set(userRef, {'walletBalance': FieldValue.increment(amt)}, SetOptions(merge: true));
          t.set(txnRef, {
            'uid': uid,
            'type': amt >= 0 ? 'credit' : 'debit',
            'amount': amt.abs(),
            'note': 'Admin: $reason',
            'ts': Timestamp.now(),
          });
        });
        return null;
      }, ok: 'Wallet updated');

  Future<void> addRider(String name, String phone) => guarded(() async {
        await db.doc('users/rider_$phone').set({
          'role': 'rider',
          'name': name,
          'phone': phone,
        }, SetOptions(merge: true));
        return null;
      }, ok: 'Rider added');

  Future<void> assignRider(String customerId, String? riderId) => guarded(() async {
        await db.doc('users/$customerId').set({'riderId': riderId}, SetOptions(merge: true));
        return null;
      }, ok: 'Route updated');

  Future<void> saveOffer(Map<String, dynamic> o) => guarded(() async {
        final id = o['id'] as String?;
        final data = Map<String, dynamic>.from(o)..remove('id');
        final col = db.collection('offers');
        if (id == null) {
          await col.add({...data, 'usedCount': 0, 'totalDiscount': 0});
        } else {
          await col.doc(id).set(data, SetOptions(merge: true));
        }
        return null;
      }, ok: 'Offer saved');

  Future<void> saveSettings(Map<String, dynamic> s) => guarded(() async {
        await db.doc('settings/app').set(s, SetOptions(merge: true));
        return null;
      }, ok: 'Settings saved');
}