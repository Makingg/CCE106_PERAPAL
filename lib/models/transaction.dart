import 'package:cloud_firestore/cloud_firestore.dart';

// PeraPal transaction model used by cash-in, cash-out, transfer, and exchange records.
class PeraTransaction {
  const PeraTransaction({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.category,
    required this.note,
    required this.date,
    required this.createdAt,
    this.toWalletId,
    this.toAmount,
    this.rateUsed,
    this.referenceNo,
  });

  final String id;
  final String walletId;
  final String type;
  final double amount;
  final String currencyCode;
  final String category;
  final String note;
  final DateTime date;
  final DateTime createdAt;
  final String? toWalletId;
  final double? toAmount;
  final double? rateUsed;
  final String? referenceNo;

  factory PeraTransaction.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    DateTime timestamp(dynamic value) {
      if (value is Timestamp) return value.toDate();
      return DateTime.now();
    }

    return PeraTransaction(
      id: snapshot.id,
      walletId: data['walletId'] as String? ?? '',
      type: data['type'] as String? ?? 'cashOut',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      currencyCode: data['currencyCode'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      note: data['note'] as String? ?? '',
      date: timestamp(data['date']),
      createdAt: timestamp(data['createdAt']),
      toWalletId: data['toWalletId'] as String?,
      toAmount: (data['toAmount'] as num?)?.toDouble(),
      rateUsed: (data['rateUsed'] as num?)?.toDouble(),
      referenceNo: data['referenceNo'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => <String, dynamic>{
        'walletId': walletId,
        'type': type,
        'amount': amount,
        'currencyCode': currencyCode,
        'category': category,
        'note': note,
        'date': Timestamp.fromDate(date),
        'createdAt': Timestamp.fromDate(createdAt),
        'toWalletId': toWalletId,
        'toAmount': toAmount,
        'rateUsed': rateUsed,
        'referenceNo': referenceNo,
      };

  PeraTransaction copyWith({
    String? id,
    String? walletId,
    String? type,
    double? amount,
    String? currencyCode,
    String? category,
    String? note,
    DateTime? date,
    DateTime? createdAt,
    String? toWalletId,
    double? toAmount,
    double? rateUsed,
    String? referenceNo,
  }) {
    return PeraTransaction(
      id: id ?? this.id,
      walletId: walletId ?? this.walletId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currencyCode: currencyCode ?? this.currencyCode,
      category: category ?? this.category,
      note: note ?? this.note,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      toWalletId: toWalletId ?? this.toWalletId,
      toAmount: toAmount ?? this.toAmount,
      rateUsed: rateUsed ?? this.rateUsed,
      referenceNo: referenceNo ?? this.referenceNo,
    );
  }
}
