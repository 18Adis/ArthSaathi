import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/services/money_service.dart';
import 'package:mobile_app/features/money/loan_math.dart';

void main() {
  test('goal amounts parse exactly including zero saved', () {
    expect(parseGoalPaise('30000.50'), 3000050);
    expect(parseGoalPaise('0', allowZero: true), 0);
    expect(parseGoalPaise('0'), isNull);
    expect(parseGoalPaise('10000000'), 1000000000);
    expect(parseGoalPaise('10000000.01'), isNull);
    expect(parseGoalPaise('5.123'), isNull);
    expect(rupeeInput(1860050), '18600.50');
  });
  test(
    'standard fixed-rate estimate for 100000 rupees at 12% for 12 months',
    () {
      final result = estimateLoan(10000000, 12, 12);
      expect(result.monthlyPaise, 888488);
      expect(result.totalPaise, 10661855);
      expect(result.interestPaise, result.totalPaise - result.principalPaise);
    },
  );
  test('zero interest and validation', () {
    final result = estimateLoan(100000, 0, 3);
    expect(result.monthlyPaise, 33333);
    expect(result.totalPaise, 100000);
    expect(result.interestPaise, 0);
    expect(parseAnnualRate('0'), 0);
    expect(parseAnnualRate('60.01'), isNull);
    expect(parseTerm('600'), 600);
    expect(parseTerm('601'), isNull);
    expect(() => estimateLoan(1000, -1, 12), throwsArgumentError);
    expect(() => estimateLoan(1000, 12, 0), throwsArgumentError);
  });
}
