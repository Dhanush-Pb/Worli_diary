import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';
import 'auth_service.dart';
import 'ist_time.dart';

/// Razorpay TEST key id (public). No secret is needed for test checkout without an order.
const kRazorpayTestKeyId = 'rzp_test_U9qOu4fvQNeXkS';

class ApiError implements Exception {
  final String message;
  ApiError(this.message);
  @override
  String toString() => message;
}

/// DEMO MODE: everything runs straight against Firestore (no Cloud Functions needed).
/// Not safe for real money. Move this logic to Cloud Functions before going live.
class Api {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static Future<Map<String, dynamic>> call(String name, [Map<String, dynamic>? data]) async {
    final d = <String, dynamic>{...?data};
    final uid = AuthService.uid;
    if (uid == null || uid.toString().isEmpty) throw ApiError('Please log in again.');
    final u = uid.toString();
    switch (name) {
      case 'addOn':
        return _addOn(u, d);
      case 'saveSubscription':
        return _saveSub(u, d);
      case 'skipDelivery':
        return _skip(u, d);
      case 'changeQuantity':
        await _db.doc('subscriptions/$u').update({'qty': (d['quantity'] as num).toInt()});
        return {};
      case 'pauseSubscription':
        await _db.doc('subscriptions/$u').update({'pausedFrom': d['from'], 'pausedTo': d['to']});
        return {};
      case 'resumeSubscription':
        await _db.doc('subscriptions/$u').update({'pausedFrom': null, 'pausedTo': null});
        return {};
      case 'quoteRecharge':
        return _quote(u, (d['amount'] as num).toInt());
      case 'createRechargeOrder':
        final a = (d['amount'] as num).toInt();
        if (a < 100 || a > 50000) throw ApiError('Amount must be ₹100 to ₹50,000.');
        return {'keyId': kRazorpayTestKeyId, 'orderId': 'local', 'amountPaise': a * 100, 'amount': a};
      case 'verifyRecharge':
        return _credit(u, d);
      case 'markDelivery':
        return _markDelivery(u, d);
    }
    throw ApiError('Unknown action $name');
  }

  static Future<String> _effectiveDate() async {
    final s = (await _db.doc('settings/app').get()).data() ?? {};
    final h = (s['cutoffHour'] as num?)?.toInt() ?? 20;
    final m = (s['cutoffMinute'] as num?)?.toInt() ?? 0;
    return Ist.isPast(h, m) ? Ist.dayAfter() : Ist.tomorrow();
  }

  static Future<Map<String, dynamic>> _addOn(String uid, Map<String, dynamic> d) async {
    final pid = d['productId'].toString();
    final rid = d['requestId'].toString();
    final p = await _db.doc('products/$pid').get();
    if (!p.exists) throw ApiError('Product not available.');
    final pd = p.data()!;
    final date = await _effectiveDate();
    final user = (await _db.doc('users/$uid').get()).data() ?? {};
    final ref = _db.doc('deliveries/${uid}_$date');
    await _db.runTransaction((t) async {
      final snap = await t.get(ref);
      final cur = snap.data();
      final ids = List<String>.from((cur?['requestIds'] as List?) ?? const []);
      if (ids.contains(rid)) return;
      final items = ((cur?['items'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final i = items.indexWhere((x) => x['productId'] == pid && x['addOn'] == true);
      if (i >= 0) {
        items[i]['qty'] = ((items[i]['qty'] as num?) ?? 0).toInt() + 1;
      } else {
        items.add({'productId': pid, 'name': pd['name'], 'qty': 1, 'price': pd['price'], 'addOn': true});
      }
      ids.add(rid);
      t.set(ref, {
        'date': date,
        'customerId': uid,
        'status': cur?['status'] ?? 'pending',
        'name': user['name'] ?? '',
        'address': user['address'] ?? '',
        'instructions': user['instructions'] ?? '',
        'riderId': user['riderId'],
        'items': items,
        'requestIds': ids,
      }, SetOptions(merge: true));
    });
    return {'message': '${pd['name']} added for ${Ist.pretty(date)}.'};
  }

  static Future<Map<String, dynamic>> _saveSub(String uid, Map<String, dynamic> d) async {
    final qty = (d['quantity'] as num).toInt();
    if (qty < 1 || qty > 50) throw ApiError('Quantity must be 1 to 50.');
    final eff = await _effectiveDate();
    final sd = d['startDate']?.toString();
    final start = (sd != null && sd.compareTo(eff) >= 0) ? sd : eff;
    await _db.doc('subscriptions/$uid').set({
      'productId': d['productId'],
      'qty': qty,
      'frequency': d['frequency'] ?? 'daily',
      'weekdays': d['weekdays'] ?? [],
      'startDate': start,
      'pausedFrom': null,
      'pausedTo': null,
      'uid': uid,
    });
    return {'message': 'Subscription started. First delivery ${Ist.pretty(start)}.'};
  }

  static Future<Map<String, dynamic>> _skip(String uid, Map<String, dynamic> d) async {
    final date = d['date'].toString();
    await _db.doc('subscription_skips/${uid}_$date').set({'customerId': uid, 'date': date});
    return {};
  }

  static Future<Map<String, dynamic>> _bonus(String uid, int amount) async {
    final o = await _db.doc('offers/recharge_bonus').get();
    if (!o.exists) return {'bonus': 0};
    final x = o.data()!;
    final today = Ist.today();
    if (x['active'] == false ||
        today.compareTo('${x['startDate']}') < 0 ||
        today.compareTo('${x['endDate']}') > 0 ||
        amount < ((x['minRecharge'] as num?) ?? 0)) {
      return {'bonus': 0};
    }
    final used = await _db
        .collection('wallet_txns')
        .where('uid', isEqualTo: uid)
        .where('offerId', isEqualTo: 'recharge_bonus')
        .get();
    if (used.size >= ((x['limitPerCustomer'] as num?)?.toInt() ?? 1)) return {'bonus': 0};
    return {'bonus': (x['value'] as num).toInt(), 'offerTitle': x['title']};
  }

  static Future<Map<String, dynamic>> _quote(String uid, int amount) async {
    final b = await _bonus(uid, amount);
    final bonus = (b['bonus'] as int?) ?? 0;
    return {'amount': amount, 'bonus': bonus, 'total': amount + bonus, 'offerTitle': b['offerTitle']};
  }

  /// Called after Razorpay reports success. Credits the wallet once per paymentId.
  static Future<Map<String, dynamic>> _credit(String uid, Map<String, dynamic> d) async {
    final pay = d['paymentId']?.toString();
    if (pay == null || pay.isEmpty) throw ApiError('Missing payment id.');
    final amount = ((d['amount'] as num?) ?? 0).toInt();
    final payRef = _db.doc('recharge_payments/$pay');
    final b = await _bonus(uid, amount);
    final bonus = (b['bonus'] as int?) ?? 0;
    var done = false;
    await _db.runTransaction((t) async {
      final ex = await t.get(payRef);
      if (ex.exists) return;
      done = true;
      t.set(payRef, {'uid': uid, 'amount': amount, 'ts': FieldValue.serverTimestamp()});
      t.set(_db.doc('users/$uid'), {'walletBalance': FieldValue.increment(amount + bonus)}, SetOptions(merge: true));
      t.set(_db.collection('wallet_txns').doc(), {
        'uid': uid, 'type': 'credit', 'amount': amount,
        'note': 'Wallet recharge (Razorpay)', 'paymentId': pay, 'ts': FieldValue.serverTimestamp(),
      });
      if (bonus > 0) {
        t.set(_db.collection('wallet_txns').doc(), {
          'uid': uid, 'type': 'bonus', 'amount': bonus,
          'note': 'Recharge bonus: ${b['offerTitle']}', 'offerId': 'recharge_bonus',
          'ts': FieldValue.serverTimestamp(),
        });
      }
    });
    return {'message': done ? '₹$amount${bonus > 0 ? ' + ₹$bonus bonus' : ''} added to your wallet.' : 'Already added.'};
  }

  static Future<Map<String, dynamic>> _markDelivery(String rider, Map<String, dynamic> d) async {
    final status = d['status'].toString();
    final ref = _db.doc('deliveries/${d['deliveryId']}');
    await _db.runTransaction((t) async {
      final s = await t.get(ref);
      if (!s.exists) throw ApiError('Delivery not found.');
      final x = s.data()!;
      if (x['status'] == status) return;
      final upd = <String, dynamic>{'status': status, 'reason': d['reason'], 'riderId': rider};
      if (status == 'delivered' && x['charged'] != true) {
        final total = ((x['items'] as List?) ?? const [])
            .fold<num>(0, (a, i) => a + ((i['price'] as num?) ?? 0) * ((i['qty'] as num?) ?? 0));
        if (total > 0) {
          t.set(_db.doc('users/${x['customerId']}'), {'walletBalance': FieldValue.increment(-total)}, SetOptions(merge: true));
          t.set(_db.collection('wallet_txns').doc(), {
            'uid': x['customerId'], 'type': 'debit', 'amount': total,
            'note': 'Delivery ${x['date']}', 'ts': FieldValue.serverTimestamp(),
          });
        }
        upd['charged'] = true;
      }
      t.update(ref, upd);
    });
    return {};
  }
}

/// Runs an action, shows a snackbar for success/failure. Returns true on success.
Future<bool> guarded(Future<Map<String, dynamic>?> Function() f, {String? ok}) async {
  try {
    final r = await f();
    final msg = r?['message']?.toString() ?? ok;
    if (msg != null) Get.snackbar('Done', msg, snackPosition: SnackPosition.BOTTOM);
    return true;
  } on ApiError catch (e) {
    Get.snackbar('Not allowed', e.message, snackPosition: SnackPosition.BOTTOM);
  } on FirebaseFunctionsException catch (e) {
    Get.snackbar('Not allowed', e.message ?? e.code, snackPosition: SnackPosition.BOTTOM);
  } catch (e) {
    Get.snackbar('Error', '$e', snackPosition: SnackPosition.BOTTOM);
  }
  return false;
}