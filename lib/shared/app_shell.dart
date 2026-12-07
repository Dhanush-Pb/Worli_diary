import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/firebase/firebase_init.dart';

Future<void> bootApp({required String title, required ThemeData theme, required Widget home}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  runApp(GetMaterialApp(title: title, debugShowCheckedModeBanner: false, theme: theme, home: home));
}
