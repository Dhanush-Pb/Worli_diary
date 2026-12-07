import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:worli_dairy/shared/svg_art.dart';
import '../core/services/auth_service.dart';

class PhoneLoginView extends StatefulWidget {
  final String title;
  final String hint;
  const PhoneLoginView({super.key, required this.title, this.hint = 'Mock OTP for test numbers: 123456'});
  @override
  State<PhoneLoginView> createState() => _S();
}

class _S extends State<PhoneLoginView> {
  final phone = TextEditingController(), otp = TextEditingController();
  bool sent = false, busy = false;

  Future<void> _send() async {
if (phone.text.length != 10) {
  Get.snackbar('Phone', 'Enter 10 digit number');
  return;
}    setState(() => busy = true);
    await AuthService.sendOtp(phone.text, onSent: () => setState(() {
          sent = true;
          busy = false;
        }), onError: (m) {
      setState(() => busy = false);
      Get.snackbar('OTP failed', m);
    });
  }

Future<void> _verify() async {
  setState(() => busy = true);
  try {
    await AuthService.verifyOtp(otp.text.trim());
  } catch (e) {
    debugPrint('LOGIN ERROR: $e');
    Get.snackbar('Login failed', '$e', duration: const Duration(seconds: 10));
  }
  if (mounted) setState(() => busy = false);
}

  @override
  Widget build(BuildContext c) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(children: [
                  SvgArt.draw(SvgArt.cow, size: 130),
                  const SizedBox(height: 12),
                  Text(widget.title, style: Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 24),
                  TextField(
                      controller: phone,
                      enabled: !sent,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      decoration: const InputDecoration(prefixText: '+91  ', labelText: 'Phone number')),
                  if (sent)
                    TextField(
                        controller: otp,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: const InputDecoration(labelText: 'Enter OTP')),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                        onPressed: busy ? null : (sent ? _verify : _send),
                        child: Text(busy ? 'Please wait...' : (sent ? 'Verify & Login' : 'Send OTP'))),
                  ),
                  const SizedBox(height: 12),
                  Text(widget.hint, style: const TextStyle(fontSize: 12)),
                ]),
              ),
            ),
          ),
        ),
      );
}