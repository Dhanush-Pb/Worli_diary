import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/ist_time.dart';

class ConsumerController extends GetxController {
  final FirebaseFirestore db = FirebaseFirestore.instance;

  // Demo customer account.
  // Replace with the authenticated customer's UID when connecting real login.
  final String uid = 'demo_consumer_001';

  final user = <String, dynamic>{}.obs;
  final products = <Product>[].obs;
  final sub = Rxn<Subscription>();
  final txns = <WalletTxn>[].obs;
  final deliveries = <Delivery>[].obs;
  final offers = <Offer>[].obs;

  final settings = <String, dynamic>{
    'cutoffHour': 20,
    'cutoffMinute': 0,
  }.obs;

  final isLoading = true.obs;
  final addingProducts = <String>{}.obs;

  final List<StreamSubscription> _streams = [];

  @override
  void onInit() {
    super.onInit();
    _listenToFirestore();
  }

  void _listenToFirestore() {
    _streams.add(
      db.collection('products').where('active', isEqualTo: true).snapshots()
          .listen((snapshot) {
        products.assignAll(
          snapshot.docs.map((d) => Product.from(d.id, d.data())).toList(),
        );
        isLoading.value = false;
      }, onError: (_) => isLoading.value = false),
    );

    _streams.add(
      db.collection('users').doc(uid).snapshots().listen((snapshot) {
        user.value = snapshot.data() ?? {};
      }),
    );

    _streams.add(
      db.collection('subscriptions').doc(uid).snapshots().listen((snapshot) {
        sub.value = snapshot.exists && snapshot.data() != null
            ? Subscription.from(snapshot.data()!)
            : null;
      }),
    );

    _streams.add(
      db.collection('wallet_txns')
          .where('uid', isEqualTo: uid)
          .snapshots()
          .listen((snapshot) {
        final list = snapshot.docs
            .map((d) => WalletTxn.from(d.data(), id: d.id))
            .toList();

        list.sort((a, b) =>
            (b.timestamp ?? DateTime(2000))
                .compareTo(a.timestamp ?? DateTime(2000)));

        txns.assignAll(list);
      }),
    );

    _streams.add(
      db.collection('deliveries')
          .where('customerId', isEqualTo: uid)
          .snapshots()
          .listen((snapshot) {
        deliveries.assignAll(
          snapshot.docs
              .map((d) => Delivery.from(d.id, d.data()))
              .toList(),
        );
      }),
    );

    _streams.add(
      db.collection('offers')
          .where('active', isEqualTo: true)
          .snapshots()
          .listen((snapshot) {
        offers.assignAll(
          snapshot.docs.map((d) => Offer.from(d.id, d.data())).toList(),
        );
      }),
    );

    _streams.add(
      db.collection('settings').doc('app').snapshots().listen((snapshot) {
        if (snapshot.exists) {
          settings.assignAll(snapshot.data() ?? {});
        }
      }),
    );
  }

  double get balance =>
      (user['walletBalance'] as num?)?.toDouble() ?? 0;

  int get streak => (user['streak'] as num?)?.toInt() ?? 0;

  List<String> get badges =>
      List<String>.from(user['badges'] ?? []);

  Product? get subscribedProduct {
    final id = sub.value?.productId;
    if (id == null) return null;

    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  double get dailyCost {
    final subscription = sub.value;
    final product = subscribedProduct;

    if (subscription == null || product == null) return 0;

    return product.price * subscription.qty;
  }

  bool get isAfterCutoff {
    final hour = (settings['cutoffHour'] as num?)?.toInt() ?? 20;
    final minute = (settings['cutoffMinute'] as num?)?.toInt() ?? 0;

    return Ist.isPast(hour, minute);
  }

  String get cutoffText {
    final hour = (settings['cutoffHour'] as num?)?.toInt() ?? 20;
    final minute = (settings['cutoffMinute'] as num?)?.toInt() ?? 0;

    final time = DateTime(2020, 1, 1, hour, minute);
    return DateFormatHelper.time(time);
  }

  String get effectiveDate =>
      isAfterCutoff ? Ist.dayAfter() : Ist.tomorrow();

  String get cutoffNote => isAfterCutoff
      ? 'Today’s cutoff has passed. Changes apply from ${Ist.pretty(Ist.dayAfter())}.'
      : 'Changes made before $cutoffText apply from tomorrow.';

  bool get lowBalance => dailyCost > 0 && balance < dailyCost * 2;

  Product? productById(String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  Future<void> addOn(String productId) async {
    if (addingProducts.contains(productId)) return;

    addingProducts.add(productId);

    try {
      final product = productById(productId);

      if (product == null || !product.active) {
        throw Exception('This product is currently unavailable.');
      }

      await db.collection('add_ons').add({
        'customerId': uid,
        'productId': product.id,
        'productName': product.name,
        'quantity': 1,
        'unit': product.unit,
        'price': product.price,
        'deliveryDate': effectiveDate,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      Get.snackbar(
        'Added successfully',
        '${product.name} added for ${Ist.pretty(effectiveDate)}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Unable to add product',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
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
  }) async {
    try {
      await db.collection('subscriptions').doc(uid).set({
        'customerId': uid,
        'productId': productId,
        'qty': quantity,
        'frequency': frequency,
        'weekdays': weekdays,
        'startDate': startDate ?? effectiveDate,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Get.snackbar('Plan updated', cutoffNote);
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> skipTomorrow() async {
    try {
      final date = effectiveDate;

      await db.collection('subscription_skips').doc('${uid}_$date').set({
        'customerId': uid,
        'date': date,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Get.snackbar('Delivery skipped', 'Skip request saved for $date');
    } catch (e) {
      Get.snackbar('Unable to skip', e.toString());
    }
  }

  Future<void> updateQuantity(int quantity) async {
    if (sub.value == null) return;

    try {
      await db.collection('subscriptions').doc(uid).update({
        'qty': quantity,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Get.snackbar('Quantity updated', cutoffNote);
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> pauseSubscription(String from, String to) async {
    try {
      await db.collection('subscriptions').doc(uid).update({
        'pausedFrom': from,
        'pausedTo': to,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Get.snackbar('Vacation saved', 'Your plan has been paused.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> resumeSubscription() async {
    try {
      await db.collection('subscriptions').doc(uid).update({
        'pausedFrom': null,
        'pausedTo': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Get.snackbar('Plan resumed', 'Your subscription is active again.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  // DEMO ONLY: This is not a real payment.
  // Replace with Razorpay + backend order creation and signature verification.
  Future<void> recharge(double amount) async {
    if (amount <= 0) return;

    try {
      await db.runTransaction((transaction) async {
        final userRef = db.collection('users').doc(uid);
        final snapshot = await transaction.get(userRef);

        final current =
            (snapshot.data()?['walletBalance'] as num?)?.toDouble() ?? 0;

        transaction.set(
          userRef,
          {'walletBalance': current + amount},
          SetOptions(merge: true),
        );

        final txnRef = db.collection('wallet_txns').doc();

        transaction.set(txnRef, {
          'uid': uid,
          'type': 'credit',
          'amount': amount,
          'description': 'Demo wallet recharge',
          'ts': FieldValue.serverTimestamp(),
        });
      });

      Get.snackbar('Demo recharge', '₹${amount.toStringAsFixed(0)} credited.');
    } catch (e) {
      Get.snackbar('Recharge failed', e.toString());
    }
  }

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
        if (instructions.trim().isNotEmpty)
          'deliveryInstructions': instructions.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Get.snackbar('Saved', 'Delivery profile updated.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> saveDeliveryInstructions(String instructions) async {
    try {
      await db.collection('users').doc(uid).set({
        'deliveryInstructions': instructions,
      }, SetOptions(merge: true));

      Get.snackbar('Saved', 'Delivery instructions updated.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  @override
  void onClose() {
    for (final stream in _streams) {
      stream.cancel();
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