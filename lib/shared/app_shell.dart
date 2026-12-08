import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/firebase/firebase_init.dart';
import '../core/services/auth_service.dart';

Future<void> bootApp({required String title, required ThemeData theme, required Widget home}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  await AuthService.restore(); // stay logged in after restart
  runApp(GetMaterialApp(title: title, debugShowCheckedModeBanner: false, theme: theme, home: home));
}
