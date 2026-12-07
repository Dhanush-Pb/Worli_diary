import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class AuthService {
  static const mockOtp = '123456';
  static String? _phone;

  static final session = Rxn<Map<String, String>>();
  static String? get uid => session.value?['uid'];
  static String? get role => session.value?['role'];

  static const _demo = {
    '9999999999': {'uid': 'consumer1', 'role': 'consumer', 'name': 'Demo Customer 1'},
    '9888888888': {'uid': 'consumer2', 'role': 'consumer', 'name': 'Demo Customer 2'},
    '9777777777': {'uid': 'rider1', 'role': 'rider', 'name': 'Demo Rider'},
    '9666666666': {'uid': 'admin1', 'role': 'admin', 'name': 'Demo Admin'},
  };

  static Future<void> sendOtp(String phone,
      {required VoidCallback onSent, required void Function(String) onError}) async {
    if (!_demo.containsKey(phone)) {
      onError('Use a demo number from the table');
      return;
    }
    _phone = phone;
    await Future.delayed(const Duration(milliseconds: 400));
    onSent();
  }

  static Future<void> verifyOtp(String otp) async {
    final p = _phone;
    if (p == null) throw Exception('Request an OTP first');
    if (otp != mockOtp) throw Exception('Wrong OTP');
    final d = _demo[p]!;
    debugPrint('LOGIN OK: ${d['role']}');
    session.value = d; // log in immediately, do not wait for Firestore
    _seed(p, d); // runs in the background
  }

  static Future<void> _seed(String p, Map<String, String> d) async {
    try {
      final ref = FirebaseFirestore.instance.doc('users/${d['uid']}');
      final snap = await ref.get().timeout(const Duration(seconds: 10));
      if (snap.exists) return;
      await ref.set({
        'phone': '+91$p',
        'role': d['role'],
        'name': d['name'],
        'address': 'Worli, Mumbai',
        if (d['role'] == 'consumer') ...{
          'walletBalance': 500,
          'streak': 0,
          'badges': <String>[],
        },
      });
    } catch (e) {
      debugPrint('SEED FAILED: $e');
    }
  }

  static Future<void> signOut() async => session.value = null;
}