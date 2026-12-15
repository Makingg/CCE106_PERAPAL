import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction.dart';
import '../utils/money.dart';

// TransactionService owns transaction streams and atomic balance effects.
class TransactionService {
  TransactionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  CollectionReference<Map<String, dynamic>> get _transactions =>
      _firestore.collection('transactions');
  CollectionReference<Map<String, dynamic>> get _wallets =>
      _firestore.collection('wallets');

  Stream<List<PeraTransaction>> watchTransactions() {
    // Keep sorting in Dart to avoid a Firestore composite-index requirement.
    return _transactions.snapshots().map((snapshot) {
      final items = snapshot.docs.map(PeraTransaction.fromFirestore).toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  Stream<List<PeraTransaction>> watchTransactionsForWallet(String walletId) {
    return _transactions.snapshots().map((snapshot) {
      final items = snapshot.docs
          .map(PeraTransaction.fromFirestore)
          .where((transaction) {
        final isWalletActivity = transaction.type == 'walletCreated' ||
            transaction.type == 'walletDeleted';
        return !isWalletActivity &&
            (transaction.walletId == walletId || transaction.toWalletId == walletId);
      }).toList();

      items.sort((a, b) {
        final dateComparison = b.date.compareTo(a.date);
        if (dateComparison != 0) return dateComparison;
        return b.createdAt.compareTo(a.createdAt);
      });
      return items;
    });
  }

  Future<void> addTransaction(PeraTransaction transaction) async {
    await _firestore.runTransaction((operation) async {
      final sourceRef = _wallets.doc(transaction.walletId);
      final sourceSnapshot = await operation.get(sourceRef);
      if (!sourceSnapshot.exists) throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');

      final sourceBalance = roundMoney((sourceSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
      if (transaction.type == 'cashOut' || transaction.type == 'transfer') {
        if (transaction.amount > sourceBalance) {
          throw FirebaseException(plugin: 'cloud_firestore', code: 'failed-precondition', message: 'Insufficient balance.');
        }
      }

      final now = FieldValue.serverTimestamp();
      final transactionRef = _transactions.doc();
      final transactionData = transaction.toFirestore();
      transactionData['createdAt'] = now;
      operation.set(transactionRef, transactionData);

      if (transaction.type == 'cashIn') {
        operation.update(sourceRef, <String, dynamic>{
          'balance': roundMoney(sourceBalance + transaction.amount),
          'updatedAt': now,
        });
      } else if (transaction.type == 'cashOut') {
        operation.update(sourceRef, <String, dynamic>{
          'balance': roundMoney(sourceBalance - transaction.amount),
          'updatedAt': now,
        });
      } else if (transaction.type == 'transfer') {
        final destinationRef = _wallets.doc(transaction.toWalletId ?? '');
        final destinationSnapshot = await operation.get(destinationRef);
        if (!destinationSnapshot.exists) {
          throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
        }
        final destinationBalance = roundMoney(
          (destinationSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0,
        );
        operation.update(sourceRef, <String, dynamic>{
          'balance': roundMoney(sourceBalance - transaction.amount),
          'updatedAt': now,
        });
        operation.update(destinationRef, <String, dynamic>{
          'balance': roundMoney(destinationBalance + (transaction.toAmount ?? transaction.amount)),
          'updatedAt': now,
        });
      }
    });
  }

  Future<void> updateTransaction(PeraTransaction oldTransaction, PeraTransaction newTransaction) async {
    await _firestore.runTransaction((operation) async {
      await _reverseEffect(operation, oldTransaction);
      await _applyEffect(operation, newTransaction);
      operation.set(_transactions.doc(newTransaction.id), newTransaction.toFirestore());
    });
  }

  Future<void> deleteTransaction(PeraTransaction transaction) async {
    await _firestore.runTransaction((operation) async {
      await _reverseEffect(operation, transaction);
      operation.delete(_transactions.doc(transaction.id));
    });
  }

  Future<void> _applyEffect(dynamic operation, PeraTransaction transaction) async {
    final sourceRef = _wallets.doc(transaction.walletId);
    final sourceSnapshot = await operation.get(sourceRef);
    if (!sourceSnapshot.exists) throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
    final sourceBalance = roundMoney((sourceSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);

    if (transaction.type == 'cashOut' || transaction.type == 'transfer') {
      if (transaction.amount > sourceBalance) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'failed-precondition', message: 'Insufficient balance.');
      }
    }

    final now = FieldValue.serverTimestamp();
    if (transaction.type == 'cashIn') {
      operation.update(sourceRef, <String, dynamic>{'balance': roundMoney(sourceBalance + transaction.amount), 'updatedAt': now});
    } else if (transaction.type == 'cashOut') {
      operation.update(sourceRef, <String, dynamic>{'balance': roundMoney(sourceBalance - transaction.amount), 'updatedAt': now});
    } else if (transaction.type == 'transfer') {
      final destinationRef = _wallets.doc(transaction.toWalletId ?? '');
      final destinationSnapshot = await operation.get(destinationRef);
      if (!destinationSnapshot.exists) throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
      final destinationBalance = roundMoney((destinationSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
      operation.update(sourceRef, <String, dynamic>{'balance': roundMoney(sourceBalance - transaction.amount), 'updatedAt': now});
      operation.update(destinationRef, <String, dynamic>{
        'balance': roundMoney(destinationBalance + (transaction.toAmount ?? transaction.amount)),
        'updatedAt': now,
      });
    } else if (transaction.type == 'exchange') {
      final destinationRef = _wallets.doc(transaction.toWalletId ?? '');
      final destinationSnapshot = await operation.get(destinationRef);
      if (!destinationSnapshot.exists) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
      }
      final destinationBalance = roundMoney((destinationSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
      operation.update(sourceRef, <String, dynamic>{
        'balance': roundMoney(sourceBalance - transaction.amount),
        'updatedAt': now,
      });
      operation.update(destinationRef, <String, dynamic>{
        'balance': roundMoney(destinationBalance + (transaction.toAmount ?? transaction.amount)),
        'updatedAt': now,
      });
    }
  }

  Future<void> _reverseEffect(dynamic operation, PeraTransaction transaction) async {
    final sourceRef = _wallets.doc(transaction.walletId);
    final sourceSnapshot = await operation.get(sourceRef);
    if (!sourceSnapshot.exists) throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
    final sourceBalance = roundMoney((sourceSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
    final now = FieldValue.serverTimestamp();

    if (transaction.type == 'cashIn') {
      operation.update(sourceRef, <String, dynamic>{
        'balance': clampMoney(sourceBalance - transaction.amount),
        'updatedAt': now,
      });
    } else if (transaction.type == 'cashOut') {
      operation.update(sourceRef, <String, dynamic>{
        'balance': roundMoney(sourceBalance + transaction.amount),
        'updatedAt': now,
      });
    } else if (transaction.type == 'transfer') {
      final destinationRef = _wallets.doc(transaction.toWalletId ?? '');
      final destinationSnapshot = await operation.get(destinationRef);
      if (!destinationSnapshot.exists) throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
      final destinationBalance = roundMoney((destinationSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
      operation.update(sourceRef, <String, dynamic>{
        'balance': roundMoney(sourceBalance + transaction.amount),
        'updatedAt': now,
      });
      operation.update(destinationRef, <String, dynamic>{
        'balance': clampMoney(destinationBalance - (transaction.toAmount ?? transaction.amount)),
        'updatedAt': now,
      });
    } else if (transaction.type == 'exchange') {
      final destinationRef = _wallets.doc(transaction.toWalletId ?? '');
      final destinationSnapshot = await operation.get(destinationRef);
      if (!destinationSnapshot.exists) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
      }
      final destinationBalance = roundMoney((destinationSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
      operation.update(sourceRef, <String, dynamic>{
        'balance': roundMoney(sourceBalance + transaction.amount),
        'updatedAt': now,
      });
      operation.update(destinationRef, <String, dynamic>{
        'balance': clampMoney(destinationBalance - (transaction.toAmount ?? 0)),
        'updatedAt': now,
      });
    }
  }

  Future<PeraTransaction> exchangeWallets({
    required String sourceWalletId,
    required String destinationWalletId,
    required double amount,
    required double rate,
  }) async {
    final now = DateTime.now();

    // Count today's exchange records in Dart to build the presentation reference number.
    final todayTransactions = await _transactions.get();
    var sequence = 1;
    final prefix = 'EX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-';
    for (final document in todayTransactions.docs) {
      final reference = document.data()['referenceNo'] as String?;
      if (reference != null && reference.startsWith(prefix)) sequence++;
    }

    final reference = '$prefix${sequence.toString().padLeft(4, '0')}';
    late PeraTransaction savedTransaction;

    await _firestore.runTransaction((operation) async {
      final sourceRef = _wallets.doc(sourceWalletId);
      final destinationRef = _wallets.doc(destinationWalletId);
      final sourceSnapshot = await operation.get(sourceRef);
      final destinationSnapshot = await operation.get(destinationRef);

      if (!sourceSnapshot.exists || !destinationSnapshot.exists) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
      }

      final sourceBalance = roundMoney((sourceSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
      if (amount <= 0 || amount > sourceBalance) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'failed-precondition', message: 'Insufficient source balance.');
      }

      final sourceCode = sourceSnapshot.data()?['currencyCode'] as String? ?? '';
      final destinationCode = destinationSnapshot.data()?['currencyCode'] as String? ?? '';
      final destinationBalance = roundMoney((destinationSnapshot.data()?['balance'] as num?)?.toDouble() ?? 0);
      final received = roundMoney(amount * rate);

      operation.update(sourceRef, <String, dynamic>{
        'balance': roundMoney(sourceBalance - amount),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      operation.update(destinationRef, <String, dynamic>{
        'balance': roundMoney(destinationBalance + received),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final transactionRef = _transactions.doc();
      savedTransaction = PeraTransaction(
        id: transactionRef.id,
        walletId: sourceWalletId,
        type: 'exchange',
        amount: roundMoney(amount),
        currencyCode: sourceCode,
        category: 'Exchange',
        note: 'Exchanged to $destinationCode',
        date: now,
        createdAt: now,
        toWalletId: destinationWalletId,
        toAmount: received,
        rateUsed: rate,
        referenceNo: reference,
      );
      operation.set(transactionRef, savedTransaction.toFirestore());
    });

    return savedTransaction;
  }
}
