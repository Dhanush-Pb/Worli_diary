import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/services/api_service.dart';
import '../core/services/auth_service.dart';

/// Shows [login] until signed in, then asks the server for the user's role
/// (server creates consumer profiles; rider/admin must be pre-seeded).
class AuthGate extends StatelessWidget {
  final String role;
  final Widget login;
  final Widget Function() home;
  const AuthGate({super.key, required this.role, required this.login, required this.home});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (c, s) {
          if (s.connectionState == ConnectionState.waiting) return const _Loader();
          if (s.data == null) return login;
          return _RoleCheck(key: ValueKey(s.data!.uid), role: role, home: home);
        },
      );
}

class _RoleCheck extends StatefulWidget {
  final String role;
  final Widget Function() home;
  const _RoleCheck({super.key, required this.role, required this.home});
  @override
  State<_RoleCheck> createState() => _RoleCheckState();
}

class _RoleCheckState extends State<_RoleCheck> {
  late final Future<Map<String, dynamic>> f = Api.call('ensureProfile', {'role': widget.role});
  Widget? _home;

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: f,
        builder: (c, s) {
          if (!s.hasData && !s.hasError) return const _Loader();
          if (s.hasError || s.data!['role'] != widget.role) {
            return Scaffold(
              body: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('This account is not allowed in this app.'),
                  const SizedBox(height: 12),
                  ElevatedButton(onPressed: AuthService.signOut, child: const Text('Sign out')),
                ]),
              ),
            );
          }
          return _home ??= widget.home();
        },
      );
}

class _Loader extends StatelessWidget {
  const _Loader();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
