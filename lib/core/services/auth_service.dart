import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const mockOtp = '123456';
  static const _prefKey = 'auth_session_v1';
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

  /// Call once at app start: keeps the customer logged in after a restart.
  static Future<void> restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_prefKey);
      if (raw == null) return;
      final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      session.value = m.map((k, v) => MapEntry(k, v.toString()));
    } catch (e) {
      debugPrint('SESSION RESTORE FAILED: $e');
    }
  }

  static Future<void> sendOtp(String phone,
      {required VoidCallback onSent, required void Function(String) onError}) async {
    // Demo numbers always work. Any other valid mobile number signs up as a NEW customer.
    final valid = RegExp(r'^[6-9]\d{9}$').hasMatch(phone);
    if (!_demo.containsKey(phone) && !valid) {
      onError('Enter a valid 10 digit mobile number');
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
    final isNew = !_demo.containsKey(p);
    final Map<String, String> d = isNew
        ? {'uid': 'consumer_$p', 'role': 'consumer', 'name': 'New Customer'}
        : Map<String, String>.from(_demo[p]!);
    debugPrint('LOGIN OK: ${d['role']}');
    session.value = d; // log in immediately, do not wait for Firestore
    _save(d);
    _seed(p, d, isNew); // runs in the background
  }

  static Future<void> _save(Map<String, String> d) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_prefKey, jsonEncode(d));
    } catch (e) {
      debugPrint('SESSION SAVE FAILED: $e');
    }
  }

  static Future<void> _seed(String p, Map<String, String> d, bool isNew) async {
    try {
      final ref = FirebaseFirestore.instance.doc('users/${d['uid']}');
      final snap = await ref.get().timeout(const Duration(seconds: 10));
      if (snap.exists) return;
      await ref.set({
        'phone': '+91$p',
        'role': d['role'],
        'name': d['name'],
        'address': isNew ? '' : 'Worli, Mumbai',
        if (d['role'] == 'consumer') ...{
          'walletBalance': isNew ? 0 : 500,
          'streak': 0,
          'badges': <String>[],
        },
      });
    } catch (e) {
      debugPrint('SEED FAILED: $e');
    }
  }

  static Future<void> signOut() async {
    session.value = null;
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_prefKey);
    } catch (_) {}
  }
}
