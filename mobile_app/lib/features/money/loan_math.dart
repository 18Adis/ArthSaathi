import 'dart:math';

import '../../core/services/money_values.dart';

class LoanEstimate {
  const LoanEstimate({
    required this.principalPaise,
    required this.monthlyPaise,
    required this.interestPaise,
    required this.totalPaise,
  });
  final int principalPaise, monthlyPaise, interestPaise, totalPaise;
}

/// Standard fixed-rate amortizing loan estimate.
/// No fees, taxes, variable rates, extra payments or lender-specific rounding.
LoanEstimate estimateLoan(
  int principalPaise,
  double annualPercent,
  int months,
) {
  if (principalPaise <= 0 ||
      principalPaise > maxGoalPaise ||
      !annualPercent.isFinite ||
      annualPercent < 0 ||
      annualPercent > 60 ||
      months < 1 ||
      months > 600) {
    throw ArgumentError('Invalid loan inputs');
  }
  final r = annualPercent / 1200;
  final payment = r == 0
      ? principalPaise / months
      : principalPaise * r / (1 - pow(1 + r, -months));
  final total = r == 0 ? principalPaise : (payment * months).round();
  return LoanEstimate(
    principalPaise: principalPaise,
    monthlyPaise: payment.round(),
    interestPaise: total - principalPaise,
    totalPaise: total,
  );
}

double? parseAnnualRate(String raw) {
  if (!RegExp(r'^[0-9]{1,2}(?:\.[0-9]{1,2})?$').hasMatch(raw.trim())) {
    return null;
  }
  final value = double.tryParse(raw.trim());
  return value != null && value >= 0 && value <= 60 ? value : null;
}

int? parseTerm(String raw) {
  if (!RegExp(r'^[0-9]{1,3}$').hasMatch(raw.trim())) return null;
  final value = int.tryParse(raw.trim());
  return value != null && value >= 1 && value <= 600 ? value : null;
}
