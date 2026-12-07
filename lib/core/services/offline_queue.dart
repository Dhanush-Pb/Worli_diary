import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent queue of rider actions. Every action carries a clientActionId so the
/// server can ignore duplicates when the same action is synced twice.
class OfflineQueue {
  static const _k = 'rider_queue_v1';
  static Future<void> _lock = Future.value();

  static Future<T> _sync<T>(Future<T> Function() f) {
    final c = Completer<T>();
    _lock = _lock.then((_) async {
      try {
        c.complete(await f());
      } catch (e) {
        c.completeError(e);
      }
    });
    return c.future;
  }

  static Future<List<Map<String, dynamic>>> _read() async {
    final p = await SharedPreferences.getInstance();
    return (jsonDecode(p.getString(_k) ?? '[]') as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<void> _write(List<Map<String, dynamic>> l) async =>
      (await SharedPreferences.getInstance()).setString(_k, jsonEncode(l));

  static Future<List<Map<String, dynamic>>> all() => _sync(_read);
  static Future<void> add(Map<String, dynamic> a) => _sync(() async => _write([...await _read(), a]));
  static Future<void> remove(String id) =>
      _sync(() async => _write((await _read()).where((a) => a['clientActionId'] != id).toList()));
}
