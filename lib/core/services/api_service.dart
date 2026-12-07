import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';
import '../firebase/firebase_init.dart';
import 'auth_service.dart';

class Api {
  static Future<Map<String, dynamic>> call(String name, [Map<String, dynamic>? data]) async {
    final r = await functions
        .httpsCallable(name)
        .call({...?data, 'uid': AuthService.uid});
    return Map<String, dynamic>.from((r.data ?? {}) as Map);
  }
}

/// Runs an action, shows a snackbar for success/failure. Returns true on success.
Future<bool> guarded(Future<Map<String, dynamic>?> Function() f, {String? ok}) async {
  try {
    final r = await f();
    final msg = r?['message']?.toString() ?? ok;
    if (msg != null) Get.snackbar('Done', msg, snackPosition: SnackPosition.BOTTOM);
    return true;
  } on FirebaseFunctionsException catch (e) {
    Get.snackbar('Not allowed', e.message ?? e.code, snackPosition: SnackPosition.BOTTOM);
  } catch (e) {
    Get.snackbar('Error', '$e', snackPosition: SnackPosition.BOTTOM);
  }
  return false;
}