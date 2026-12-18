import 'package:intl/intl.dart';

import 'config.dart';

final NumberFormat _amount = NumberFormat('#,##0.00');
final NumberFormat _compact = NumberFormat.compact();
final DateFormat _date = DateFormat('dd MMM yyyy');
final DateFormat _dateTime = DateFormat('dd MMM yyyy, HH:mm');

/// The backend reports approval timestamps in UTC; the company operates in
/// Addis Ababa (UTC+3, no daylight saving).
const Duration _addisAbabaOffset = Duration(hours: 3);

String formatAmount(double value) =>
    '${_amount.format(value)} ${AppConfig.currency}';

String formatCompactAmount(double value) =>
    '${_compact.format(value)} ${AppConfig.currency}';

String formatDate(DateTime? value) => value == null ? '—' : _date.format(value);

/// Formats a UTC timestamp as Addis Ababa date and time (`15 Dec 2026, 11:37`).
String formatDateTime(DateTime? value) => value == null
    ? '—'
    : _dateTime.format(value.toUtc().add(_addisAbabaOffset));

String formatQuantity(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(2);
