import 'package:cloud_firestore/cloud_firestore.dart';

class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.balance,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String currencyCode;
  final double balance;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Converts a Firestore document into a typed Wallet object.
  factory Wallet.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};

    return Wallet(
      id: snapshot.id,
      name: data['name'] as String? ?? '',
      currencyCode: data['currencyCode'] as String? ?? '',
      balance: (data['balance'] as num?)?.toDouble() ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'name': name,
      'currencyCode': currencyCode,
      'balance': balance,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Wallet copyWith({
    String? name,
    String? currencyCode,
    double? balance,
    DateTime? updatedAt,
  }) {
    return Wallet(
      id: id,
      name: name ?? this.name,
      currencyCode: currencyCode ?? this.currencyCode,
      balance: balance ?? this.balance,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
