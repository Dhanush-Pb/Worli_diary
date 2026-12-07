import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/models.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/ist_time.dart';
import '../../../core/services/offline_queue.dart';

class RiderController extends GetxController {
  final db = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final stops = <Delivery>[].obs;
  final localStatus = <String, String>{}.obs; // deliveryId -> queued status (not yet synced)
  final pendingCount = 0.obs;
  final settings = <String, dynamic>{'lockoutHour': 7, 'lockoutMinute': 0}.obs;
  final _streams = <StreamSubscription>[];
  bool _flushing = false;

  @override
  void onInit() {
    super.onInit();
    _streams.addAll([
      db.collection('deliveries').where('riderId', isEqualTo: uid).where('date', isEqualTo: Ist.today()).snapshots().listen((s) {
        final l = s.docs.map((d) => Delivery.from(d.id, d.data())).toList()..sort((a, b) => a.seq.compareTo(b.seq));
        stops.assignAll(l);
      }),
      db.doc('settings/app').snapshots().listen((s) {
        if (s.exists) settings.assignAll(s.data()!);
      }),
      Connectivity().onConnectivityChanged.listen((r) {
        if (!r.contains(ConnectivityResult.none)) flush();
      }),
    ]);
    _loadQueue().then((_) => flush());
  }

  @override
  void onClose() {
    for (final s in _streams) {
      s.cancel();
    }
    super.onClose();
  }

  /// UI hint only. The server decides using its own clock.
  bool get lockedOut => Ist.isPast((settings['lockoutHour'] as num).toInt(), (settings['lockoutMinute'] as num).toInt());

  String statusOf(Delivery d) => localStatus[d.id] ?? d.status;

  /// Total units per product to pick up at the hub.
  Map<String, int> get loadSummary {
    final m = <String, int>{};
    for (final d in stops) {
      for (final i in d.items) {
        m[i['name']] = (m[i['name']] ?? 0) + (i['qty'] as int);
      }
    }
    return m;
  }

  int count(String s) => stops.where((d) => statusOf(d) == s).length;

  Future<void> _loadQueue() async {
    final q = await OfflineQueue.all();
    localStatus.assignAll({for (final a in q) a['deliveryId'] as String: a['status'] as String});
    pendingCount.value = q.length;
  }

  Future<void> mark(Delivery d, String status, {String? reason}) async {
    if (status == 'delivered' && lockedOut) {
      Get.snackbar('Locked', 'Delivery window is closed. Stops are now Not delivered.');
      return;
    }
    double? lat, lng;
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      final pos = await Geolocator.getCurrentPosition(timeLimit: const Duration(seconds: 4));
      lat = pos.latitude;
      lng = pos.longitude;
    } catch (_) {}
    final action = {
      'clientActionId': const Uuid().v4(),
      'deliveryId': d.id,
      'status': status,
      'reason': reason,
      'lat': lat,
      'lng': lng,
      'clientTs': DateTime.now().millisecondsSinceEpoch, // informational only; server uses its own time
    };
    await OfflineQueue.add(action);
    await _loadQueue();
    flush();
  }

  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      for (final a in await OfflineQueue.all()) {
        try {
          await Api.call('markDelivery', a);
          await OfflineQueue.remove(a['clientActionId']);
        } on FirebaseFunctionsException catch (e) {
          if (e.code == 'unavailable' || e.code == 'deadline-exceeded') break; // offline: keep and retry later
          await OfflineQueue.remove(a['clientActionId']); // server rejected: drop it
          Get.snackbar('Rejected by server', e.message ?? e.code);
        } catch (_) {
          break;
        }
      }
    } finally {
      _flushing = false;
      await _loadQueue();
    }
  }

  Future<void> navigate(Delivery d) async {
    final q = (d.lat != null && d.lng != null) ? '${d.lat},${d.lng}' : Uri.encodeComponent(d.address);
    await launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$q'),
        mode: LaunchMode.externalApplication);
  }
}
