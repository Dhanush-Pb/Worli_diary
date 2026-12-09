import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/services/auth_service.dart';

class AdminLoginView extends StatefulWidget {
  const AdminLoginView({super.key});

  @override
  State<AdminLoginView> createState() => _AdminLoginViewState();
}

class _AdminLoginViewState extends State<AdminLoginView> {
  final phone = TextEditingController(text: '9000000000');
  final otp = TextEditingController();
  final otpFocus = FocusNode();

  bool sent = false;
  bool busy = false;

  Timer? _timer;
  int _resendIn = 0;

  // ---- Palette: blue + white + cream -------------------------------------
  static const cream = Color(0xFFF7F5EF);
  static const creamDeep = Color(0xFFEFEBDF);
  static const white = Color(0xFFFFFFFF);
  static const blue = Color(0xFF7896B5);
  static const deepBlue = Color(0xFF425D78);
  static const inkBlue = Color(0xFF2B3E52);
  static const paleBlue = Color(0xFFEAF0F6);
  static const border = Color(0xFFE5EAF0);
  static const textDark = Color(0xFF39434D);
  static const muted = Color(0xFF858C94);

  // Swap this with any image you like (see notes). For best reliability,
  // download one and use Image.asset('assets/images/login_cow.jpg') instead.
  static const cowImage =
      'https://images.unsplash.com/photo-1715104278809-4edddeb42189'
      '?auto=format&fit=crop&w=1600&q=85';

  @override
  void initState() {
    super.initState();
    otpFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    phone.dispose();
    otp.dispose();
    otpFocus.dispose();
    super.dispose();
  }

  // ---- Logic (same behaviour as before) ----------------------------------

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendIn = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_resendIn <= 1) {
        t.cancel();
        setState(() => _resendIn = 0);
      } else {
        setState(() => _resendIn--);
      }
    });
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
          _startCountdown();
          otpFocus.requestFocus();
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
          'This number is not registered as an admin',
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

  void _changeNumber() {
    _timer?.cancel();
    setState(() {
      sent = false;
      _resendIn = 0;
      otp.clear();
    });
  }

  // ---- Left / top: photo panel -------------------------------------------

  Widget _imagePanel({required bool compact}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            cowImage,
            fit: BoxFit.cover,
            frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              child: child,
            ),
            errorBuilder: (_, __, ___) => const _ImageFallback(),
          ),
          // Soft blue wash so text is always readable
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.45, 1],
                colors: [
                  inkBlue.withOpacity(0.10),
                  inkBlue.withOpacity(0.10),
                  inkBlue.withOpacity(0.85),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 18 : 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand chip
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                  decoration: BoxDecoration(
                    color: white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: paleBlue,
                        child: Icon(
                          Icons.water_drop_rounded,
                          size: 15,
                          color: deepBlue,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Worli Dairy',
                        style: TextStyle(
                          color: deepBlue,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  compact ? 'Fresh, every morning.' : 'Fresh milk,\nevery morning.',
                  style: TextStyle(
                    color: white,
                    fontSize: compact ? 24 : 38,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Collections, deliveries and customers,\nall managed from one place.',
                    style: TextStyle(
                      color: white.withOpacity(0.9),
                      fontSize: 14.5,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: const [
                      _GlassChip(icon: Icons.local_shipping_outlined, text: 'Deliveries'),
                      _GlassChip(icon: Icons.groups_2_outlined, text: 'Customers'),
                      _GlassChip(icon: Icons.insights_rounded, text: 'Reports'),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Inputs --------------------------------------------------------------

  Widget _phoneField() {
    return TextField(
      controller: phone,
      enabled: !sent && !busy,
      keyboardType: TextInputType.number,
      maxLength: 10,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onSubmitted: (_) => _send(),
      style: const TextStyle(
        color: textDark,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
      ),
      decoration: InputDecoration(
        counterText: '',
        hintText: '00000 00000',
        hintStyle: TextStyle(color: muted.withOpacity(0.5)),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16, right: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text('🇮🇳', style: TextStyle(fontSize: 18)),
              SizedBox(width: 8),
              Text(
                '+91',
                style: TextStyle(
                  color: deepBlue,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              SizedBox(width: 12),
              SizedBox(
                height: 22,
                child: VerticalDivider(width: 1, color: border, thickness: 1.2),
              ),
            ],
          ),
        ),
        suffixIcon: sent
            ? const Icon(Icons.check_circle_rounded, color: blue, size: 22)
            : null,
        filled: true,
        fillColor: sent ? paleBlue.withOpacity(0.6) : cream.withOpacity(0.55),
        contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        border: _outline(border),
        enabledBorder: _outline(border),
        disabledBorder: _outline(border),
        focusedBorder: _outline(blue, width: 1.6),
      ),
    );
  }

  OutlineInputBorder _outline(Color c, {double width = 1}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: width),
      );

  /// 6 separate boxes driven by one invisible TextField.
  Widget _otpField() {
    final len = otp.text.length;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => otpFocus.requestFocus(),
      child: SizedBox(
        height: 60,
        child: Stack(
          children: [
            Row(
              children: List.generate(6, (i) {
                final filled = i < len;
                final active = otpFocus.hasFocus && i == (len > 5 ? 5 : len);
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == 5 ? 0 : 8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: filled ? paleBlue : cream.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? blue : (filled ? blue.withOpacity(0.5) : border),
                          width: active ? 1.8 : 1,
                        ),
                      ),
                      child: Text(
                        filled ? otp.text[i] : '',
                        style: const TextStyle(
                          color: inkBlue,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: otp,
                  focusNode: otpFocus,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  enableInteractiveSelection: false,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  autofillHints: const [AutofillHints.oneTimeCode],
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                  ),
                  onChanged: (v) {
                    setState(() {});
                    if (v.length == 6 && !busy) _verify();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: const TextStyle(
            color: deepBlue,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  // ---- Card ----------------------------------------------------------------

  Widget _stepBar() {
    Widget seg(bool on) => Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            height: 4,
            decoration: BoxDecoration(
              color: on ? blue : border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
    return Row(
      children: [
        seg(true),
        const SizedBox(width: 6),
        seg(sent),
      ],
    );
  }

  Widget _resendRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: busy ? null : _changeNumber,
            icon: const Icon(Icons.edit_outlined, size: 16, color: blue),
            label: const Text(
              'Change number',
              style: TextStyle(color: blue, fontWeight: FontWeight.w700),
            ),
          ),
          _resendIn > 0
              ? Text(
                  'Resend in 0:${_resendIn.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: muted, fontSize: 12.5),
                )
              : TextButton(
                  onPressed: busy ? null : _send,
                  child: const Text(
                    'Resend OTP',
                    style: TextStyle(color: deepBlue, fontWeight: FontWeight.w800),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _loginCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: deepBlue.withOpacity(0.08),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepBar(),
          const SizedBox(height: 26),
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: paleBlue,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: deepBlue,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Admin console',
                style: TextStyle(
                  color: muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOut,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.04, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(sent),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sent ? 'Check your phone' : 'Welcome back',
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  sent
                      ? 'We sent a 6 digit code to +91 ${phone.text}.'
                      : 'Enter your registered mobile number to get a one-time code.',
                  style: const TextStyle(color: muted, fontSize: 13.5, height: 1.55),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          _label('Mobile number'),
          _phoneField(),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: sent
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      _label('Verification code'),
                      _otpField(),
                      _resendRow(),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
          SizedBox(height: sent ? 8 : 22),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: busy ? null : (sent ? _verify : _send),
              style: ElevatedButton.styleFrom(
                backgroundColor: deepBlue,
                disabledBackgroundColor: blue.withOpacity(0.7),
                foregroundColor: white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: white, strokeWidth: 2.2),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          sent ? 'Verify and sign in' : 'Send OTP',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.arrow_forward_rounded, size: 19),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cream.withOpacity(0.7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: const [
                Icon(Icons.verified_user_outlined, color: blue, size: 19),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Only registered administrators can sign in.',
                    style: TextStyle(color: muted, fontSize: 11.5, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Page ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: Stack(
        children: [
          // soft background shapes
          Positioned(
            top: -120,
            right: -90,
            child: _blob(340, paleBlue),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: _blob(380, creamDeep),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                if (c.maxWidth >= 900) return _wide();
                return _narrow(c);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _blob(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );

  Widget _wide() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1250),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Row(
            children: [
              Expanded(
                flex: 11,
                child: SizedBox(height: 640, child: _imagePanel(compact: false)),
              ),
              const SizedBox(width: 56),
              Expanded(
                flex: 9,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: SingleChildScrollView(child: _loginCard()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _narrow(BoxConstraints c) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              SizedBox(
                height: c.maxWidth < 500 ? 170 : 240,
                width: double.infinity,
                child: _imagePanel(compact: true),
              ),
              const SizedBox(height: 18),
              _loginCard(),
              const SizedBox(height: 20),
              const Text(
                'Worli Dairy Administration',
                style: TextStyle(color: muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Small helper widgets -----------------------------------------------

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown if the network image fails, so the panel never looks broken.
class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEAF0F6), Color(0xFF7896B5)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.agriculture_rounded, size: 90, color: Colors.white70),
      ),
    );
  }
}