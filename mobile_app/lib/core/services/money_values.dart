const maxGoalPaise = 1000000000;

int? parseGoalPaise(String raw, {bool allowZero = false}) {
  final match = RegExp(r'^([0-9]{1,8})(?:\.([0-9]{1,2}))?$')
      .firstMatch(raw.trim());
  if (match == null) return null;
  final amount =
      int.parse(match.group(1)!) * 100 +
      int.parse((match.group(2) ?? '').padRight(2, '0'));
  return amount >= (allowZero ? 0 : 1) && amount <= maxGoalPaise
      ? amount
      : null;
}

String rupeeInput(int paise) =>
    '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';
