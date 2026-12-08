import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/auth_service.dart';
import '../../../shared/svg_art.dart';

class AdminLoginView extends StatefulWidget {
  const AdminLoginView({super.key});
  @override
  State<AdminLoginView> createState() => _S();
}
  //
class _S extends State<AdminLoginView> {
  final phone = TextEditingController(text: '9666666666');
  final otp = TextEditingController();
  bool sent = false, busy = false;

  @override
  void dispose() {
    phone.dispose();
    otp.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (phone.text.length != 10) {
      Get.snackbar('Phone', 'Enter 10 digit number');
      return;
    }
    setState(() => busy = true);
    await AuthService.sendOtp(
      phone.text,
      onSent: () {
        if (!mounted) return;
        setState(() {
          sent = true;
          busy = false;
        });
      },
      onError: (m) {
        if (!mounted) return;
        setState(() => busy = false);
        Get.snackbar('OTP failed', m);
      },
    );
  }

  Future<void> _verify() async {
    setState(() => busy = true);
    try {
      await AuthService.verifyOtp(otp.text.trim());
      if (AuthService.role != 'admin') {
        await AuthService.signOut();
        Get.snackbar('Not allowed', 'This number is not an admin');
      }
    } catch (e) {
      Get.snackbar('Login failed', '$e', duration: const Duration(seconds: 8));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SizedBox(
            width: 380,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SvgArt.draw(SvgArt.cow, size: 110),
              const SizedBox(height: 8),
              const Text('Worli Admin', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 20),
              TextField(
                controller: phone,
                enabled: !sent,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(prefixText: '+91  ', labelText: 'Phone number'),
              ),
              if (sent)
                TextField(
                  controller: otp,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'Enter OTP'),
                ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: busy ? null : (sent ? _verify : _send),
                child: Text(busy ? 'Please wait...' : (sent ? 'Verify & Login' : 'Send OTP')),
              ),
              const SizedBox(height: 12),
              const Text('Demo admin: 9666666666, OTP 123456', style: TextStyle(fontSize: 12)),
            ]),
          ),
        ),
      );
}