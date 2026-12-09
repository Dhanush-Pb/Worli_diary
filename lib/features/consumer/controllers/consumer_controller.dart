import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:worli_dairy/core/models/models.dart';
import 'package:worli_dairy/core/services/api_service.dart';
import 'package:worli_dairy/core/services/auth_service.dart';
import 'package:worli_dairy/core/services/ist_time.dart';

/// Everything the customer app needs. The phone only ASKS; the server (Cloud Functions)
/// decides the cutoff, prices, offers, streaks and wallet. Values computed here
/// (schedule, "covers N deliveries", estimated saving) are for display only.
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

  /// In-app updates ("Your delivery has arrived").
  final notices = <String>[].obs;

  /// Month shown on the wallet statement (first day of the month, IST).
  final statementMonth = DateTime(Ist.now().year, Ist.now().month, 1).obs;

  /// Ticks every few seconds so the cutoff banners change at 8:00 PM without a restart.
  final clock = Ist.now().obs;
  Timer? _ticker;

  final List<StreamSubscription> _streams = [];
  Razorpay? _razorpay;
  int _pendingAmount = 0;
  bool _paying = false;
  final paying = false.obs;

  // delivery notification state
  final Map<String, String> _lastStatus = {};
  bool _deliveriesPrimed = false;

  // Streak milestones (the server pays the rewards).
  static const milestones = [7, 30, 90];

  /// Text under each milestone. Edit these so they match what your server pays.
  static const milestoneRewards = {
    7: 'Badge + reward credit',
    30: 'Badge + free add-on / credit',
    90: 'Badge + big reward credit',
  };

  static const _pendingKey = 'pending_recharge_verify_v1';

  @override
  void onInit() {
    super.onInit();
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) => clock.value = Ist.now());

    if (!kIsWeb) {
      _razorpay = Razorpay()
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaid)
        ..on(Razorpay.EVENT_PAYMENT_ERROR, _onPayError)
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    }
    _listenToFirestore();
    _retryPendingVerification();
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
        _notifyStatusChanges(list);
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
  // Basic read-only helpers
  // ---------------------------------------------------------------

  double get balance => (user['walletBalance'] as num?)?.toDouble() ?? 0;
  int get streak => (user['streak'] as num?)?.toInt() ?? 0;
  List<String> get badges => List<String>.from(user['badges'] ?? []);
  String get userName => user['name']?.toString() ?? '';
  String get address => user['address']?.toString() ?? '';
  bool get hasAddress => address.trim().isNotEmpty;

  /// Empty glass bottles the customer still has to hand back.
  int get bottlesDue => (user['bottlesDue'] as num?)?.toInt() ?? 0;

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

  /// Products that can be put on a plan (not one-time items like ghee or trial packs).
  List<Product> get subscribableProducts =>
      products.where((p) => p.active && p.canSubscribe).toList();

  /// Cost of one delivery of the plan.
  double get dailyCost {
    final s = sub.value;
    final p = subscribedProduct;
    if (s == null || p == null) return 0;
    return p.price * s.qty;
  }

  // ---------------------------------------------------------------
  // IST dates and the 8 PM cutoff (all reactive through [clock])
  // ---------------------------------------------------------------

  String get todayKey => Ist.key(clock.value);
  String get tomorrowKey => Ist.addDays(todayKey, 1);
  String get dayAfterKey => Ist.addDays(todayKey, 2);

  int get _cutoffHour => (settings['cutoffHour'] as num?)?.toInt() ?? 20;
  int get _cutoffMinute => (settings['cutoffMinute'] as num?)?.toInt() ?? 0;

  bool get isAfterCutoff => Ist.isPastAt(clock.value, _cutoffHour, _cutoffMinute);

  String get cutoffText =>
      DateFormatHelper.time(DateTime(2020, 1, 1, _cutoffHour, _cutoffMinute));

  /// First date a change can apply to: tomorrow before the cutoff, otherwise the day after.
  String get effectiveDate => isAfterCutoff ? dayAfterKey : tomorrowKey;

  String get cutoffNote => isAfterCutoff
      ? 'The $cutoffText cutoff has passed. Changes now apply from ${Ist.pretty(dayAfterKey)}.'
      : 'Changes made before $cutoffText apply from tomorrow.';

  /// "3h 20m" until the cutoff, or '' when it has passed.
  String get cutoffCountdown {
    if (isAfterCutoff) return '';
    final now = clock.value;
    final target = DateTime.utc(now.year, now.month, now.day, _cutoffHour, _cutoffMinute);
    final d = target.difference(now);
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m < 1 ? 1 : m}m';
  }

  // ---------------------------------------------------------------
  // Schedule (display only)
  // ---------------------------------------------------------------

  /// Does a plan with these settings deliver on [date]? (ignores pauses and skips)
  static bool scheduleMatches(
      String frequency, List<int> weekdays, String startDate, String date) {
    if (startDate.isEmpty || date.compareTo(startDate) < 0) return false;
    switch (frequency) {
      case 'alternate':
        return Ist.daysBetween(startDate, date) % 2 == 0;
      case 'weekdays':
        return weekdays.contains(Ist.parse(date).weekday);
      default:
        return true;
    }
  }

  bool isScheduledOn(String date) {
    final s = sub.value;
    if (s == null) return false;
    return scheduleMatches(s.frequency, s.weekdays, s.startDate, date);
  }

  bool isPausedOn(String date) {
    final s = sub.value;
    final from = s?.pausedFrom ?? '';
    final to = s?.pausedTo ?? '';
    if (from.isEmpty || to.isEmpty) return false;
    return date.compareTo(from) >= 0 && date.compareTo(to) <= 0;
  }

  bool isSkipped(String date) => skipDates.contains(date);

  bool willDeliverOn(String date) =>
      isScheduledOn(date) && !isPausedOn(date) && !isSkipped(date);

  /// 'PAUSED', 'PAUSE SCHEDULED' or null (no pause, or the pause is over).
  String? get pauseLabel {
    final s = sub.value;
    final from = s?.pausedFrom ?? '';
    final to = s?.pausedTo ?? '';
    if (from.isEmpty || to.isEmpty) return null;
    final t = todayKey;
    if (t.compareTo(to) > 0) return null;
    return t.compareTo(from) >= 0 ? 'PAUSED' : 'PAUSE SCHEDULED';
  }

  /// The next [count] dates (starting tomorrow) on which a delivery will happen.
  List<String> upcomingDeliveryDates(int count, {int horizonDays = 120, String? from}) {
    final out = <String>[];
    var d = from ?? tomorrowKey;
    for (var i = 0; i < horizonDays && out.length < count; i++) {
      if (willDeliverOn(d)) out.add(d);
      d = Ist.addDays(d, 1);
    }
    return out;
  }

  String? get nextDeliveryDate {
    final l = upcomingDeliveryDates(1);
    return l.isEmpty ? null : l.first;
  }

  /// The date "skip" will really apply to: the first delivery on or after [effectiveDate].
  String? get nextSkippableDate {
    final l = upcomingDeliveryDates(1, from: effectiveDate);
    return l.isEmpty ? null : l.first;
  }

  // ---------------------------------------------------------------
  // Wallet cover
  // ---------------------------------------------------------------

  /// How many of the coming deliveries the wallet pays for.
  int get deliveriesCovered {
    final cost = dailyCost;
    if (cost <= 0) return 0;
    var left = balance;
    var n = 0;
    final total = upcomingDeliveryDates(60).length;
    for (var i = 0; i < total; i++) {
      if (left + 0.001 >= cost) {
        left -= cost;
        n++;
      } else {
        break;
      }
    }
    return n;
  }

  /// True when the wallet covers less than 2 of the coming deliveries.
  bool get lowBalance {
    if (dailyCost <= 0) return false;
    final upcoming = upcomingDeliveryDates(2).length;
    if (upcoming == 0) return false; // paused or nothing planned
    return deliveriesCovered < upcoming;
  }

  // ---------------------------------------------------------------
  // Calendar / day status
  // ---------------------------------------------------------------

  List<Delivery> deliveriesOn(String date) =>
      deliveries.where((d) => d.date == date).toList();

  /// delivered / not_delivered / skipped / paused / pending, or null when nothing is planned.
  String? dayStatus(String date) {
    final docs = deliveriesOn(date);
    for (final w in const ['delivered', 'not_delivered', 'skipped']) {
      if (docs.any((d) => d.status == w)) return w;
    }
    if (isSkipped(date)) return 'skipped';
    if (isPausedOn(date)) return 'paused';
    if (docs.any((d) => d.status == 'pending')) return 'pending';
    if (date.compareTo(todayKey) >= 0 && willDeliverOn(date)) return 'pending';
    return null;
  }

  /// Lines like "2 × Cow Milk" for what will be / was delivered on [date].
  List<String> orderLines(String date) {
    final lines = <String>[];
    for (final d in deliveriesOn(date).where((d) => d.status != 'skipped')) {
      if (d.items.isNotEmpty) {
        for (final i in d.items) {
          final q = (i['qty'] ?? i['quantity'] ?? 1);
          lines.add('$q × ${i['name'] ?? 'Item'}');
        }
      } else {
        lines.add('${d.quantity} × ${d.productName}');
      }
    }
    if (lines.isEmpty && willDeliverOn(date)) {
      final s = sub.value!;
      lines.add('${s.qty} × ${subscribedProduct?.name ?? 'Subscription'}');
    }
    return lines;
  }

  // ---------------------------------------------------------------
  // Offers
  // ---------------------------------------------------------------

  /// Active offers whose start and end date include today.
  List<Offer> get visibleOffers {
    final t = todayKey;
    return offers
        .where((o) =>
            o.active &&
            (o.startDate.isEmpty || o.startDate.compareTo(t) <= 0) &&
            (o.endDate.isEmpty || o.endDate.compareTo(t) >= 0))
        .toList();
  }

  /// How many times this customer used the offer (read from the user document if the
  /// server writes `offerUsage: {offerId: count}` or `usedOffers: [offerId, ...]`).
  int offerUsedCount(Offer o) {
    final m = user['offerUsage'];
    if (m is Map) return (m[o.id] as num?)?.toInt() ?? 0;
    final l = user['usedOffers'];
    if (l is List) return l.where((e) => e == o.id).length;
    return 0;
  }

  bool offerExhausted(Offer o) => offerUsedCount(o) >= o.limitPerCustomer;

  Offer? get firstWeekOffer {
    for (final o in visibleOffers) {
      if (o.type == 'first_week' && !offerExhausted(o)) return o;
    }
    return null;
  }

  /// ESTIMATE of the first-week saving (the server calculates the real amount).
  /// `first_week` offers are treated as "value % off the first 7 days".
  double estimateFirstWeekSaving({
    required Product product,
    required int qty,
    required String frequency,
    required List<int> weekdays,
    required String startDate,
  }) {
    final offer = firstWeekOffer;
    if (offer == null || sub.value != null) return 0;
    var n = 0;
    for (var i = 0; i < 7; i++) {
      if (scheduleMatches(frequency, weekdays, startDate, Ist.addDays(startDate, i))) n++;
    }
    return product.price * qty * n * offer.value / 100;
  }

  int deliveriesInFirstWeek({
    required String frequency,
    required List<int> weekdays,
    required String startDate,
  }) {
    var n = 0;
    for (var i = 0; i < 7; i++) {
      if (scheduleMatches(frequency, weekdays, startDate, Ist.addDays(startDate, i))) n++;
    }
    return n;
  }

  // ---------------------------------------------------------------
  // Delivery notifications (in-app)
  // ---------------------------------------------------------------

  void _notifyStatusChanges(List<Delivery> list) {
    final today = Ist.today();
    for (final d in list) {
      final prev = _lastStatus[d.id];
      _lastStatus[d.id] = d.status;
      if (!_deliveriesPrimed || prev == d.status || d.date != today) continue;
      if (d.status == 'delivered') {
        _notify('Delivered', 'Your order (${d.units} item${d.units == 1 ? '' : 's'}) has been delivered.');
      } else if (d.status == 'not_delivered') {
        final why = (d.reason ?? '').isEmpty ? '' : ' (${d.reason!.replaceAll('_', ' ')})';
        _notify('Not delivered', 'We could not deliver today$why. You are not charged for it.');
      }
    }
    _deliveriesPrimed = true;
  }

  void _notify(String title, String body) {
    notices.insert(0, '$title: $body');
    if (notices.length > 5) notices.removeRange(5, notices.length);
    Get.snackbar(title, body, snackPosition: SnackPosition.TOP);
  }

  void clearNotices() => notices.clear();

  // ---------------------------------------------------------------
  // Actions. The server applies the cutoff, prices, offers and wallet.
  // ---------------------------------------------------------------

  /// Adds [qty] of a product to the next delivery. Each unit is its own request with its
  /// own id, so a retried tap can never add twice.
  Future<void> addOn(String productId, {int qty = 1}) async {
    if (addingProducts.contains(productId)) return;
    addingProducts.add(productId);
    var added = 0;
    String? lastMessage;
    try {
      for (var i = 0; i < qty; i++) {
        final r = await Api.call('addOn', {
          'productId': productId,
          'requestId': const Uuid().v4(),
        });
        added++;
        lastMessage = r['message']?.toString();
      }
      Get.snackbar('Added',
          lastMessage ?? '$added item${added == 1 ? '' : 's'} added for ${Ist.pretty(effectiveDate)}.',
          snackPosition: SnackPosition.BOTTOM);
    } on ApiError catch (e) {
      Get.snackbar('Could not add', e.message, snackPosition: SnackPosition.BOTTOM);
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar(added > 0 ? 'Partly added ($added of $qty)' : 'Could not add',
          _friendly(e),
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      debugPrint('addOn failed: $e');
      Get.snackbar('Could not add', '$e',
          snackPosition: SnackPosition.BOTTOM);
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
          }), ok: 'Subscription saved.');

  /// Skips the delivery on [date] (defaults to the first date a change can apply to).
  Future<void> skipDelivery([String? date]) => guarded(
      () => Api.call('skipDelivery', {'date': date ?? effectiveDate}),
      ok: 'Delivery skipped.');

  Future<void> skipTomorrow() => skipDelivery(effectiveDate);

  Future<void> updateQuantity(int quantity) {
    if (sub.value == null) return Future.value();
    return guarded(() => Api.call('changeQuantity', {'quantity': quantity}),
        ok: 'Quantity updated from ${Ist.pretty(effectiveDate)}.');
  }

  Future<void> pauseSubscription(String from, String to) =>
      guarded(() => Api.call('pauseSubscription', {'from': from, 'to': to}),
          ok: 'Subscription paused.');

  Future<void> resumeSubscription() =>
      guarded(() => Api.call('resumeSubscription'), ok: 'Subscription resumed.');

  String _friendly(FirebaseFunctionsException e) {
    switch (e.code) {
      case 'unavailable':
      case 'deadline-exceeded':
        return 'No internet. Check your connection and try again.';
      case 'unauthenticated':
        return 'Please log in again.';
      case 'permission-denied':
        return 'This account is not allowed to do that.';
      case 'internal':
        // Server crashed or the caller had no real login. Log the detail for debugging.
        debugPrint('Cloud Function internal error: code=${e.code} message=${e.message} details=${e.details}');
        return 'Something went wrong on our side. Please try again.';
      default:
        final m = (e.message ?? '').trim();
        return (m.isEmpty || m.toLowerCase() == 'internal') ? e.code : m;
    }
  }

  // ---------------------------------------------------------------
  // Wallet recharge (Razorpay test mode)
  // 1) server creates the order  2) Razorpay checkout
  // 3) server verifies the signature and credits the wallet once
  // The key SECRET never reaches the app; only the public key id does.
  // ---------------------------------------------------------------

  /// What the customer gets (amount + bonus). Shown BEFORE paying. Null when it failed.
  Future<Map<String, dynamic>?> quoteRecharge(int amount) async {
    try {
      return await Api.call('quoteRecharge', {'amount': amount});
    } catch (_) {
      return null;
    }
  }

  void _setPaying(bool v) {
    _paying = v;
    paying.value = v;
  }

  Future<void> recharge(int rupees) async {
    if (kIsWeb || _razorpay == null) {
      Get.snackbar('Use the Android app', 'Razorpay payments work in the mobile app only.');
      return;
    }
    if (_paying) return;
    _setPaying(true);
    try {
      final o = await Api.call('createRechargeOrder', {'amount': rupees});
      if (o['keyId'] == null || o['orderId'] == null) {
        throw Exception('Payment order could not be created.');
      }
      _pendingAmount = rupees;
      _razorpay!.open({
        'key': o['keyId'],
        'amount': o['amountPaise'],
        'currency': 'INR',
        'name': 'Worli Dairy',
        'description': 'Wallet recharge',
        'timeout': 300,
        'retry': {'enabled': true, 'max_count': 2},
        'theme': {'color': '#1769AA'},
        'prefill': {'contact': user['phone']?.toString() ?? ''},
      });
    } on FirebaseFunctionsException catch (e) {
      _setPaying(false);
      Get.snackbar('Recharge failed', _friendly(e));
    } catch (e) {
      _setPaying(false);
      Get.snackbar('Recharge failed', e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _onPaid(PaymentSuccessResponse r) async {
    // The money is already taken. Save the proof first, so that if the app is closed
    // or the network drops, we verify it on the next start. The server ignores repeats.
    final data = {
      'uid': uid,
      'orderId': r.orderId,
      'paymentId': r.paymentId,
      'signature': r.signature,
      'amount': _pendingAmount,
    };
    await _savePending(data);
    final done = await _verifyPayment(data);
    if (!done) {
      Get.snackbar('Still verifying',
          'Payment received. Your wallet will update shortly.');
    }
    _setPaying(false);
  }

  void _onPayError(PaymentFailureResponse r) {
    _setPaying(false);
    final msg = (r.message ?? '').trim();
    Get.snackbar('Payment not completed',
        msg.isEmpty || msg.toLowerCase().contains('cancel') ? 'Payment cancelled. You were not charged.' : msg);
  }

  void _onExternalWallet(ExternalWalletResponse r) {
    _setPaying(false);
    Get.snackbar('Wallet app', 'Finish the payment in ${r.walletName ?? 'your wallet app'}. Your balance updates after it is confirmed.');
  }

  /// Returns true when finished (success or a final answer from the server).
  Future<bool> _verifyPayment(Map<String, dynamic> data) async {
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        final res = await Api.call('verifyRecharge', {
          'orderId': data['orderId'],
          'paymentId': data['paymentId'],
          'signature': data['signature'],
          'amount': data['amount'],
        });
        await _clearPending();
        Get.snackbar('Wallet updated', res['message']?.toString() ?? 'Money added to your wallet.');
        return true;
      } on ApiError catch (e) {
        await _clearPending();
        Get.snackbar('Payment check failed', e.message);
        return true;
      } on FirebaseFunctionsException catch (e) {
        if (e.code != 'unavailable' && e.code != 'deadline-exceeded') {
          await _clearPending();
          Get.snackbar('Payment check failed', e.message ?? e.code);
          return true;
        }
      } catch (_) {}
      await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
    }
    return false; // keep it saved, we try again at next start
  }

  Future<void> _savePending(Map<String, dynamic> data) async {
    try {
      (await SharedPreferences.getInstance()).setString(_pendingKey, jsonEncode(data));
    } catch (_) {}
  }

  Future<void> _clearPending() async {
    try {
      (await SharedPreferences.getInstance()).remove(_pendingKey);
    } catch (_) {}
  }

  Future<void> _retryPendingVerification() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_pendingKey);
      if (raw == null) return;
      final data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      if (data['uid'] != uid) return;
      await _verifyPayment(data);
    } catch (_) {}
  }

  // ---------------------------------------------------------------
  // Wallet statement
  // ---------------------------------------------------------------

  static bool isCredit(WalletTxn t) {
    final s = t.type.toLowerCase();
    const credits = ['credit', 'recharge', 'offer', 'reward', 'refund', 'bonus', 'topup', 'cashback'];
    return credits.any((c) => s.contains(c));
  }

  static bool isOfferLine(WalletTxn t) {
    final s = t.type.toLowerCase();
    return s.contains('offer') || s.contains('bonus') || s.contains('reward') || s.contains('cashback');
  }

  DateTime? _istOf(WalletTxn t) =>
      t.ts?.toUtc().add(const Duration(hours: 5, minutes: 30));

  List<WalletTxn> get monthTxns {
    final m = statementMonth.value;
    return txns.where((t) {
      final d = _istOf(t);
      return d != null && d.year == m.year && d.month == m.month;
    }).toList();
  }

  double get monthRecharged => monthTxns
      .where((t) => isCredit(t) && !isOfferLine(t))
      .fold(0.0, (a, t) => a + t.amount);

  double get monthOffers =>
      monthTxns.where(isOfferLine).fold(0.0, (a, t) => a + t.amount);

  double get monthSpent =>
      monthTxns.where((t) => !isCredit(t)).fold(0.0, (a, t) => a + t.amount);

  void shiftStatementMonth(int delta) {
    final m = statementMonth.value;
    statementMonth.value = DateTime(m.year, m.month + delta, 1);
  }

  // ---------------------------------------------------------------
  // Profile and complaints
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

  /// Saves a complaint (spoilt / leaked / missed). [photoUrl] is the uploaded photo, if any.
  Future<bool> submitComplaint({
    required String type,
    required String note,
    String? deliveryId,
    String? date,
    String? photoUrl,
  }) async {
    try {
      await db.collection('complaints').add({
        'customerId': uid,
        'customerName': userName,
        'type': type,
        'note': note.trim(),
        'deliveryId': deliveryId,
        'date': date,
        'photoUrl': photoUrl,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      Get.snackbar('Could not send', 'Check your internet and try again.');
      return false;
    }
  }

  @override
  void onClose() {
    _ticker?.cancel();
    _razorpay?.clear();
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