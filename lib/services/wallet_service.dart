import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/wallet.dart';

// This service owns every Cloud Firestore operation used by PeraPal.
class WalletService {
  WalletService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  CollectionReference<Map<String, dynamic>> get _wallets =>
      _firestore.collection('wallets');
  CollectionReference<Map<String, dynamic>> get _transactions =>
      _firestore.collection('transactions');

  // Streams all wallets in real time, with newest wallets returned first.
  Stream<List<Wallet>> watchWallets() {
    return _wallets
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(Wallet.fromFirestore).toList();
    });
  }

  // Loads a wallet once; the provider uses this for the details screen.
  Future<Wallet> getWallet(String walletId) async {
    try {
      final snapshot = await _wallets.doc(walletId).get();
      if (!snapshot.exists) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Wallet not found.',
        );
      }
      return Wallet.fromFirestore(snapshot);
    } on FirebaseException {
      rethrow;
    } catch (_) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unknown',
        message: 'Could not load the wallet.',
      );
    }
  }

  // Creates a wallet and sets both Firestore timestamps.
  Future<void> createWallet(Wallet wallet) async {
    try {
      final now = Timestamp.now();
      final walletRef = _wallets.doc();
      final activityRef = _transactions.doc();
      await _firestore.runTransaction((operation) async {
        operation.set(walletRef, <String, dynamic>{
          'name': wallet.name.trim(),
          'currencyCode': wallet.currencyCode,
          'balance': wallet.balance,
          'createdAt': now,
          'updatedAt': now,
        });
        operation.set(activityRef, <String, dynamic>{
          'walletId': walletRef.id,
          'type': 'walletCreated',
          'amount': wallet.balance,
          'currencyCode': wallet.currencyCode,
          'category': 'Wallet created',
          'note': wallet.name.trim(),
          'date': now,
          'createdAt': now,
        });
      });
    } on FirebaseException {
      rethrow;
    } catch (_) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unknown',
        message: 'Could not add the wallet.',
      );
    }
  }

  // Updates only editable fields: name and balance.
  Future<void> updateWallet(Wallet wallet) async {
    try {
      await _wallets.doc(wallet.id).update(<String, dynamic>{
        'name': wallet.name.trim(),
        'balance': wallet.balance,
        'updatedAt': Timestamp.now(),
      });
    } on FirebaseException {
      rethrow;
    } catch (_) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unknown',
        message: 'Could not update the wallet.',
      );
    }
  }

  // Deletes a wallet document after the screen confirms the action.
  Future<void> deleteWallet(String walletId) async {
    try {
      final walletRef = _wallets.doc(walletId);
      final activityRef = _transactions.doc();
      await _firestore.runTransaction((operation) async {
        final snapshot = await operation.get(walletRef);
        if (!snapshot.exists) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'not-found',
            message: 'Wallet not found.',
          );
        }

        final data = snapshot.data() ?? <String, dynamic>{};
        final now = Timestamp.now();
        operation.set(activityRef, <String, dynamic>{
          'walletId': walletId,
          'type': 'walletDeleted',
          'amount': (data['balance'] as num?)?.toDouble() ?? 0,
          'currencyCode': data['currencyCode'] as String? ?? '',
          'category': 'Wallet deleted',
          'note': data['name'] as String? ?? '',
          'date': now,
          'createdAt': now,
        });
        operation.delete(walletRef);
      });
    } on FirebaseException {
      rethrow;
    } catch (_) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unknown',
        message: 'Could not delete the wallet.',
      );
    }
  }
}
