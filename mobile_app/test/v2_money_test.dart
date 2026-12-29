import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/services/money_service.dart';

void main() {
  test('amount parsing uses exact paise and rejects invalid values', () {
    expect(parseExpensePaise('0.01'), 1);
    expect(parseExpensePaise('125.50'), 12550);
    expect(parseExpensePaise('1000000'), 100000000);
    for (final value in ['0', '-1', '2.333', '1000000.01', 'NaN', '1e3', '']) {
      expect(parseExpensePaise(value), isNull);
    }
  });
  test('client expense IDs are valid distinct UUID v4 strings', () {
    final first = expenseUuid();
    expect(
      first,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(expenseUuid(), isNot(first));
  });
  test('date keys are calendar dates, not UTC timestamps', () {
    expect(dateKey(DateTime(2026, 12, 1)), '2026-12-01');
    expect(monthKey(DateTime(2026, 12, 31)), '2026-12');
  });
}
