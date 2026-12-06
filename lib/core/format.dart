import 'package:intl/intl.dart';

import 'config.dart';

final NumberFormat _amount = NumberFormat('#,##0.00');
final NumberFormat _compact = NumberFormat.compact();
final DateFormat _date = DateFormat('dd MMM yyyy');

String formatAmount(double value) =>
    '${AppConfig.currency} ${_amount.format(value)}';

String formatCompactAmount(double value) =>
    '${AppConfig.currency} ${_compact.format(value)}';

String formatDate(DateTime? value) => value == null ? '—' : _date.format(value);

String formatQuantity(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(2);
