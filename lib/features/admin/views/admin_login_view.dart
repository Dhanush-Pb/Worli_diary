import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/auth_service.dart';
import '../../../shared/svg_art.dart';

class AdminLoginView extends StatefulWidget {
  const AdminLoginView({super.key});
  @override
  State<AdminLoginView> createState() => _S();
}

class _S extends State<AdminLoginView> {
  final e = TextEditingController(), p = TextEditingController();
  bool busy = false;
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
              TextField(controller: e, decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 10),
              TextField(controller: p, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
              const SizedBox(height: 16),
              ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setState(() => busy = true);
                          try {
                            await AuthService.emailLogin(e.text.trim(), p.text);
                          } catch (_) {
                            Get.snackbar('Login failed', 'Check email and password');
                          }
                          if (mounted) setState(() => busy = false);
                        },
                  child: const Text('Login')),
            ]),
          ),
        ),
      );
}
