import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/services/auth_service.dart';

class AuthGate extends StatelessWidget {
  final String role;
  final Widget login;
  final Widget Function() home;
  const AuthGate({super.key, required this.role, required this.login, required this.home});

  @override
  Widget build(BuildContext context) => Obx(() {
        final r = AuthService.role;
        if (r == null) return login;
        if (r != role) return _WrongApp(expected: role);
        return home();
      });
}

class _WrongApp extends StatelessWidget {
  final String expected;
  const _WrongApp({required this.expected});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('This number is not a $expected account.',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: AuthService.signOut, child: const Text('Back to login')),
          ]),
        ),
      );
}