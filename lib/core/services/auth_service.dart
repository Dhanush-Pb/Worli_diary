import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static ConfirmationResult? _web;
  static String? _verId;

  /// Mock OTP: add test numbers in Firebase console (e.g. +91 9999900001 -> 123456).
  static Future<void> sendOtp(String phone, {required VoidCallback onSent, required void Function(String) onError}) async {
    final full = '+91$phone';
    try {
      if (kIsWeb) {
        _web = await _auth.signInWithPhoneNumber(full);
        onSent();
        return;
      }
      await _auth.verifyPhoneNumber(
        phoneNumber: full,
        verificationCompleted: (c) async => _auth.signInWithCredential(c),
        verificationFailed: (e) => onError(e.message ?? 'Could not send OTP'),
        codeSent: (id, _) {
          _verId = id;
          onSent();
        },
        codeAutoRetrievalTimeout: (id) => _verId = id,
      );
    } catch (e) {
      onError('$e');
    }
  }

  static Future<void> verifyOtp(String otp) async {
    if (kIsWeb) {
      await _web!.confirm(otp);
    } else {
      await _auth.signInWithCredential(
          PhoneAuthProvider.credential(verificationId: _verId!, smsCode: otp));
    }
  }

  static Future<void> emailLogin(String e, String p) =>
      _auth.signInWithEmailAndPassword(email: e, password: p);

  static Future<void> signOut() => _auth.signOut();
}
