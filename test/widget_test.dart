import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/services/ist_time.dart';

void main() {
  test('IST day keys have yyyy-MM-dd format', () {
    expect(RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(Ist.today()), true);
    expect(Ist.tomorrow().compareTo(Ist.today()) > 0, true);
  });
}