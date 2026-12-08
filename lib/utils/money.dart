import 'dart:math';

// Central money helpers prevent inconsistent rounding and negative balances.
double roundMoney(double value) {
  if (!value.isFinite) return 0;
  final result = (value * 100).roundToDouble() / 100;
  return result.isNegative ? 0 : result;
}

bool isValidMoneyText(String value) {
  final normalized = value.trim();
  if (normalized.isEmpty) return false;
  return RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(normalized);
}

double clampMoney(double value) => max(0, roundMoney(value));
