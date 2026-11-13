import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nepal_heritage/core/utils/formatters.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  test('initialsOf returns first and last initials', () {
    expect(initialsOf('Sita Kumari Sharma'), 'SS');
    expect(initialsOf('Traveller'), 'T');
    expect(initialsOf('   '), 'NH');
  });

  test('formatNumber adds thousands separators', () {
    expect(formatNumber(2420), '2,420');
    expect(formatNumber(null), '0');
  });

  test('formatDateRange uses a compact range within one month', () {
    final start = DateTime(2026, 10, 18);
    final end = DateTime(2026, 10, 22);
    expect(formatDateRange(start, end, 'en'), '18 – 22 Oct 2026');
  });
}
