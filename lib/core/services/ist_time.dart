import 'package:intl/intl.dart';

/// All dates in the app are IST ("yyyy-MM-dd" strings), whatever the phone's time zone.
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

  static bool isPast(int hour, int minute) => isPastAt(now(), hour, minute);

  /// Same as [isPast] but for a given IST time. Easy to unit test.
  static bool isPastAt(DateTime at, int hour, int minute) =>
      at.hour * 60 + at.minute >= hour * 60 + minute;

  static String pretty(String date) {
    try {
      return DateFormat('EEE, d MMM').format(DateTime.parse(date));
    } catch (_) {
      return date;
    }
  }

  // ---- helpers for date keys ("yyyy-MM-dd") ----

  /// Parses a date key as a UTC midnight, so day maths never shifts with the phone zone.
  static DateTime parse(String key) {
    final p = key.split('-');
    return DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  static String addDays(String key, int days) =>
      Ist.key(parse(key).add(Duration(days: days)));

  static int daysBetween(String from, String to) =>
      parse(to).difference(parse(from)).inDays;

  /// A plain local date (for showDatePicker) from a date key.
  static DateTime localDate(String key) {
    final p = parse(key);
    return DateTime(p.year, p.month, p.day);
  }
}
