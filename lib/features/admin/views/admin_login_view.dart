
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/services/auth_service.dart';
import '../../../shared/svg_art.dart';

class AdminLoginView extends StatefulWidget {
  const AdminLoginView({super.key});

  @override
  State<AdminLoginView> createState() => _AdminLoginViewState();
}

class _AdminLoginViewState extends State<AdminLoginView> {
  final phone = TextEditingController(text: '9000000000');
  final otp = TextEditingController();

  bool sent = false;
  bool busy = false;

  static const green = Color(0xFF174D36);
  static const lightGreen = Color(0xFF2D7952);
  static const cream = Color(0xFFF7F8F0);
  static const gold = Color(0xFFD9B96E);

  @override
  void dispose() {
    phone.dispose();
    otp.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (phone.text.trim().length != 10) {
      Get.snackbar('Invalid phone', 'Enter a valid 10 digit number');
      return;
    }

    setState(() => busy = true);

    try {
      await AuthService.sendOtp(
        phone.text.trim(),
        onSent: () {
          if (!mounted) return;
          setState(() {
            sent = true;
            busy = false;
          });
        },
        onError: (message) {
          if (!mounted) return;
          setState(() => busy = false);
          Get.snackbar('OTP failed', message);
        },
      );
    } catch (e) {
      if (mounted) setState(() => busy = false);
      Get.snackbar('Error', '$e');
    }
  }

  Future<void> _verify() async {
    if (otp.text.trim().length != 6) {
      Get.snackbar('Invalid OTP', 'Enter the 6 digit OTP');
      return;
    }

    setState(() => busy = true);

    try {
      await AuthService.verifyOtp(otp.text.trim());

      if (AuthService.role != 'admin') {
        await AuthService.signOut();
        Get.snackbar(
          'Access denied',
          'This number is not registered as an administrator.',
        );
      }
    } catch (e) {
      Get.snackbar(
        'Login failed',
        '$e',
        duration: const Duration(seconds: 8),
      );
    }

    if (mounted) setState(() => busy = false);
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: green),
      filled: true,
      fillColor: const Color(0xFFF7F8F5),
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 19,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE5E9E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: lightGreen, width: 1.5),
      ),
    );
  }

  Widget _brandPanel() {
    return Container(
      padding: const EdgeInsets.all(45),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF174D36), Color(0xFF0D3023)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.045),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -90,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.04),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.agriculture_rounded,
                      color: gold,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'WORLI DAIRY',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Center(
                child: Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.12),
                    ),
                  ),
                  child: Center(
                    child: SvgArt.draw(SvgArt.cow, size: 155),
                  ),
                ),
              ),
              const SizedBox(height: 35),
              const Text(
                'Freshness starts\nwith great care.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 35,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Manage your dairy operations, products,\ndeliveries and customers in one place.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: 14,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 35),
              Row(
                children: [
                  const Icon(Icons.eco, color: gold, size: 19),
                  const SizedBox(width: 9),
                  Text(
                    'QUALITY  •  FRESHNESS  •  TRUST',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 10,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                '© Worli Dairy Management',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _loginPanel() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 410),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 30,
            vertical: 35,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2EA),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: green,
                  size: 28,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Welcome back',
                style: TextStyle(
                  color: green,
                  fontSize: 31,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                sent
                    ? 'Enter the verification code sent to your phone.'
                    : 'Sign in to access your dairy administration dashboard.',
                style: const TextStyle(
                  color: Color(0xFF777F77),
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 35),

              const Text(
                'PHONE NUMBER',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: green,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                enabled: !sent && !busy,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: _decoration(
                  '10 digit mobile number',
                  Icons.phone_android_rounded,
                ).copyWith(
                  prefixText: '+91  ',
                  prefixStyle: const TextStyle(
                    color: green,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              if (sent) ...[
                const SizedBox(height: 20),
                const Text(
                  'VERIFICATION CODE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: green,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: otp,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: _decoration(
                    'Enter 6 digit OTP',
                    Icons.lock_outline_rounded,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () {
                            setState(() {
                              sent = false;
                              otp.clear();
                            });
                          },
                    child: const Text(
                      'Change phone number',
                      style: TextStyle(color: lightGreen),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: busy ? null : (sent ? _verify : _send),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 23,
                          height: 23,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              sent ? 'Verify & Sign In' : 'Send OTP',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.arrow_forward_rounded),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 28),
              const Divider(color: Color(0xFFE7EAE3)),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: lightGreen,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Secure administrator access. Only authorized accounts can enter.',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= 850;

            if (desktop) {
              return Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: _brandPanel(),
                  ),
                  Expanded(
                    flex: 5,
                    child: Container(
                      color: Colors.white,
                      child: SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: _loginPanel(),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return Container(
              color: cream,
              alignment: Alignment.center,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 35),
                    Container(
                      width: 105,
                      height: 105,
                      decoration: const BoxDecoration(
                        color: green,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: SvgArt.draw(SvgArt.cow, size: 72),
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'WORLI DAIRY',
                      style: TextStyle(
                        color: green,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 25),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: green.withOpacity(0.07),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: _loginPanel(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'FRESHNESS • QUALITY • TRUST',
                      style: TextStyle(
                        color: green.withOpacity(0.65),
                        fontSize: 10,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 25),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
