import 'package:intl/intl.dart';

String moneyAmount(int paise) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '\u20b9',
  decimalDigits: paise % 100 == 0 ? 0 : 2,
).format(paise / 100);
