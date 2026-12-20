import 'package:intl/intl.dart';

String formatMoney(num value, {int decimals = 2}) =>
    NumberFormat('#,##0.${'0' * decimals}').format(value);
