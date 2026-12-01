import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/wallet.dart';

// This service owns every Cloud Firestore operation used by PeraPal.
class WalletService {
  WalletService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  CollectionReference<Map<String, dynamic>> get _wallets =>
      _firestore.collection('wallets');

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

  // Returns true when another wallet already uses the selected currency.
  Future<bool> currencyExists(String currencyCode, {String? exceptId}) async {
    try {
      final result = await _wallets
          .where('currencyCode', isEqualTo: currencyCode)
          .limit(2)
          .get();

      if (exceptId == null) return result.docs.isNotEmpty;
      return result.docs.any((document) => document.id != exceptId);
    } on FirebaseException {
      rethrow;
    } catch (_) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unknown',
        message: 'Could not check currency availability.',
      );
    }
  }

  // Creates a wallet and sets both Firestore timestamps.
  Future<void> createWallet(Wallet wallet) async {
    try {
      final now = Timestamp.now();
      await _wallets.doc().set(<String, dynamic>{
        'name': wallet.name.trim(),
        'currencyCode': wallet.currencyCode,
        'balance': wallet.balance,
        'createdAt': now,
        'updatedAt': now,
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
      await _wallets.doc(walletId).delete();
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
