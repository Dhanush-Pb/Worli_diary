import 'package:intl/intl.dart';

/// UI-only IST helpers. The server is the real authority for cutoff and lockout.
class Ist {
  static DateTime now() => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  static String key(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  static String today() => key(now());
  static String tomorrow() => key(now().add(const Duration(days: 1)));
  static String dayAfter() => key(now().add(const Duration(days: 2)));
  static bool isPast(int h, int m) => now().hour * 60 + now().minute >= h * 60 + m;
  static String pretty(String ymd) => DateFormat('EEE, d MMM').format(DateTime.parse(ymd));
}
