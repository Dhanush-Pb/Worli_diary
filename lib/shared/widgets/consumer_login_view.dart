import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:worli_dairy/core/services/auth_service.dart';
import 'package:worli_dairy/shared/svg_art.dart';

/// Polished login screen for the consumer app.
/// Same AuthService flow as PhoneLoginView, so AuthGate works unchanged:
///   AuthGate(role: 'consumer', login: const ConsumerLoginView(), home: ...)
class ConsumerLoginView extends StatefulWidget {
  final String title;
  final String subtitle;
  final String hint;

  /// Hero photo. Change this URL to any dairy/milk image you like.
  final String heroImageUrl;

  const ConsumerLoginView({
    super.key,
    this.title = 'Worli Dairy',
    this.subtitle = 'Farm-fresh milk, delivered to your doorstep every morning.',
    this.hint = 'Mock OTP for test numbers: 123456',
    this.heroImageUrl =
        'https://images.unsplash.com/photo-1550583724-b2692b85b150?auto=format&fit=crop&w=1200&q=80',
  });

  @override
  State<ConsumerLoginView> createState() => _ConsumerLoginViewState();
}

class _ConsumerLoginViewState extends State<ConsumerLoginView> {
  static const _primary = Color(0xFF1B6CA8);
  static const _primaryDark = Color(0xFF0D3B66);
  static const _cream = Color(0xFFFFF9EF);

  final phone = TextEditingController();
  final otp = TextEditingController();
  bool sent = false, busy = false;

  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void dispose() {
    _timer?.cancel();
    phone.dispose();
    otp.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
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
        _startTimer();
      },
      onError: (m) {
        if (mounted) setState(() => busy = false);
        Get.snackbar('OTP failed', m);
      },
    );
  }

  Future<void> _verify() async {
    if (otp.text.trim().length != 6) {
      Get.snackbar('OTP', 'Enter the 6 digit OTP');
      return;
    }
    setState(() => busy = true);
    try {
      await AuthService.verifyOtp(otp.text.trim());
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      Get.snackbar('Login failed', '$e', duration: const Duration(seconds: 10));
    }
    if (mounted) setState(() => busy = false);
  }

  void _changeNumber() {
    _timer?.cancel();
    setState(() {
      sent = false;
      otp.clear();
      _secondsLeft = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final heroH = (h * 0.42).clamp(280.0, 420.0);

    return Scaffold(
      backgroundColor: _cream,
      body: Stack(
        children: [
          // ---------- Hero image ----------
          SizedBox(
            height: heroH,
            width: double.infinity,
            child: Stack(fit: StackFit.expand, children: [
              Image.network(
                widget.heroImageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (c, child, p) => p == null ? child : _heroFallback(),
                errorBuilder: (c, e, s) => _heroFallback(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _primaryDark.withOpacity(0.55),
                      _primaryDark.withOpacity(0.15),
                      _primaryDark.withOpacity(0.75),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.92),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.water_drop_rounded, color: _primary, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Text(widget.title,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3)),
                  ]),
                ),
              ),
            ]),
          ),

          // ---------- Card ----------
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(top: heroH - 70),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: h - heroH + 70),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(26, 30, 26, 28),
                  decoration: const BoxDecoration(
                    color: _cream,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                    boxShadow: [
                      BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -6)),
                    ],
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(sent ? 'Verify your number' : 'Welcome back 👋',
                                      style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w900,
                                          color: _primaryDark)),
                                  const SizedBox(height: 6),
                                  Text(
                                    sent
                                        ? 'We sent a 6-digit code to +91 ${phone.text}'
                                        : widget.subtitle,
                                    style: TextStyle(
                                        fontSize: 14, height: 1.4, color: Colors.grey.shade700),
                                  ),
                                ],
                              ),
                            ),
                            SvgArt.draw(SvgArt.cow, size: 64),
                          ]),
                          const SizedBox(height: 26),

                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween(begin: const Offset(0.06, 0), end: Offset.zero)
                                    .animate(anim),
                                child: child,
                              ),
                            ),
                            child: sent ? _otpStep() : _phoneStep(),
                          ),

                          const SizedBox(height: 22),
                          _primaryButton(),
                          const SizedBox(height: 22),

                          if (!sent) _trustRow(),
                          const SizedBox(height: 18),
                          Center(
                            child: Text(widget.hint,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              'By continuing you agree to our Terms & Privacy Policy',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Pieces ----------

  Widget _heroFallback() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_primary, _primaryDark],
          ),
        ),
      );

  Widget _phoneStep() => Column(
        key: const ValueKey('phone'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mobile number',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: _primaryDark)),
          const SizedBox(height: 8),
          Container(
            decoration: _fieldDecoration(),
            child: TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 1.2),
              onSubmitted: (_) => busy ? null : _send(),
              decoration: InputDecoration(
                counterText: '',
                hintText: '98765 43210',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w500),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('🇮🇳', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    const Text('+91',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 10),
                    Container(width: 1.2, height: 24, color: Colors.grey.shade300),
                  ]),
                ),
              ),
            ),
          ),
        ],
      );

  Widget _otpStep() => Column(
        key: const ValueKey('otp'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Enter OTP',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: _primaryDark)),
          const SizedBox(height: 8),
          Container(
            decoration: _fieldDecoration(),
            child: TextField(
              controller: otp,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 14),
              onChanged: (v) {
                if (v.length == 6 && !busy) _verify();
              },
              decoration: InputDecoration(
                counterText: '',
                hintText: '••••••',
                hintStyle: TextStyle(color: Colors.grey.shade300, letterSpacing: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton.icon(
              onPressed: busy ? null : _changeNumber,
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: const Text('Change number'),
              style: TextButton.styleFrom(foregroundColor: _primary),
            ),
            _secondsLeft > 0
                ? Text('Resend in ${_secondsLeft}s',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13))
                : TextButton(
                    onPressed: busy ? null : _send,
                    style: TextButton.styleFrom(foregroundColor: _primary),
                    child: const Text('Resend OTP', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
          ]),
        ],
      );

  BoxDecoration _fieldDecoration() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3EAF2), width: 1.4),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      );

  Widget _primaryButton() => SizedBox(
        width: double.infinity,
        height: 56,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: busy
                  ? [Colors.grey.shade400, Colors.grey.shade500]
                  : const [_primary, _primaryDark],
            ),
            boxShadow: busy
                ? null
                : [
                    BoxShadow(
                        color: _primary.withOpacity(0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 8)),
                  ],
          ),
          child: ElevatedButton(
            onPressed: busy ? null : (sent ? _verify : _send),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white70,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            child: busy
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(sent ? 'Verify & Login' : 'Send OTP',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 20),
                  ]),
          ),
        ),
      );

  Widget _trustRow() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          _TrustChip(icon: Icons.eco_rounded, label: 'Farm fresh'),
          _TrustChip(icon: Icons.local_shipping_rounded, label: 'Morning delivery'),
          _TrustChip(icon: Icons.verified_rounded, label: 'Pure & tested'),
        ],
      );
}

class _TrustChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TrustChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1B6CA8).withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: const Color(0xFF1B6CA8), size: 22),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.grey.shade700)),
      ]);
}