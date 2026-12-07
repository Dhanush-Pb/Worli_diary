import 'package:intl/intl.dart';

class Ist {
  static DateTime now() {
    return DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
  }

  static String key(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  static String today() => key(now());

  static String tomorrow() =>
      key(now().add(const Duration(days: 1)));

  static String dayAfter() =>
      key(now().add(const Duration(days: 2)));

  static bool isPast(int hour, int minute) {
    final current = now();
    return current.hour * 60 + current.minute >= hour * 60 + minute;
  }

  static String pretty(String date) {
    try {
      return DateFormat('EEE, d MMM').format(DateTime.parse(date));
    } catch (_) {
      return date;
    }
  }
}