import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

// RateService owns Frankfurter API requests and Firestore rate caching.
class RateService {
  RateService({FirebaseFirestore? firestore, http.Client? client})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _client = client ?? http.Client();

  final FirebaseFirestore _firestore;
  final http.Client _client;
  static const _timeout = Duration(seconds: 12);

  Future<Map<String, String>> fetchCurrencies() async {
    final uri = Uri.parse('https://api.frankfurter.dev/v1/currencies');
    final response = await _client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) throw Exception('Could not load currencies.');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final currencies = data.map((code, name) => MapEntry(code, name.toString()));

    await _firestore.collection('rates').doc('currencyList').set(<String, dynamic>{
      'currencies': currencies,
      'fetchedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return currencies;
  }

  Future<Map<String, String>> getCachedCurrencies() async {
    final snapshot = await _firestore.collection('rates').doc('currencyList').get();
    final raw = snapshot.data()?['currencies'];
    if (raw is! Map) return <String, String>{};
    return raw.map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<double?> getCachedRate(String base, String target) async {
    try {
      final snapshot = await _firestore.collection('rates').doc('${base}_$target').get();
      final rate = snapshot.data()?['rate'];
      if (rate is num) return rate.toDouble();
      return null;
    } on FirebaseException {
      rethrow;
    }
  }

  Future<DateTime?> getCacheTime(String base, String target) async {
    final snapshot = await _firestore.collection('rates').doc('${base}_$target').get();
    final fetchedAt = snapshot.data()?['fetchedAt'];
    if (fetchedAt is Timestamp) return fetchedAt.toDate();
    return null;
  }

  Future<double> fetchLatestRate(String base, String target) async {
    final uri = Uri.parse('https://api.frankfurter.dev/v1/latest?base=$base&symbols=$target');
    final response = await _client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) throw Exception('Could not update the exchange rate.');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rates = data['rates'] as Map<String, dynamic>?;
    final rate = rates?[target];
    if (rate is! num) throw Exception('Rate not available for $base to $target.');

    final value = rate.toDouble();
    await _firestore.collection('rates').doc('${base}_$target').set(<String, dynamic>{
      'base': base,
      'target': target,
      'rate': value,
      'fetchedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return value;
  }

  Future<Map<DateTime, double>> fetchTimeSeries(
    String base,
    String target,
    RateDateRange range,
  ) async {
    final start = '${range.start.year}-${range.start.month.toString().padLeft(2, '0')}-${range.start.day.toString().padLeft(2, '0')}';
    final end = '${range.end.year}-${range.end.month.toString().padLeft(2, '0')}-${range.end.day.toString().padLeft(2, '0')}';
    final uri = Uri.parse('https://api.frankfurter.dev/v1/$start..$end?base=$base&symbols=$target');
    final response = await _client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) throw Exception('Could not load the rate trend.');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rawRates = data['rates'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final result = <DateTime, double>{};
    rawRates.forEach((date, values) {
      final parsed = DateTime.tryParse(date);
      final rate = (values as Map<String, dynamic>?)?[target];
      if (parsed != null && rate is num) result[parsed] = rate.toDouble();
    });

    await _firestore.collection('rates').doc('trend_${base}_$target').set(<String, dynamic>{
      'base': base,
      'target': target,
      'start': start,
      'end': end,
      'rates': result.map((date, value) => MapEntry(date.toIso8601String(), value)),
      'fetchedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return result;
  }
}

// Date range class avoids another package while keeping time-series calls typed.
class RateDateRange {
  const RateDateRange(this.start, this.end);
  final DateTime start;
  final DateTime end;
}
