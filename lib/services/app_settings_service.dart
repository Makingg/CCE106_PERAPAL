import 'package:cloud_firestore/cloud_firestore.dart';

// Stores app-wide settings in the Firestore settings/app document.
class AppSettingsService {
  AppSettingsService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<String> getHomeCurrency() async {
    try {
      final snapshot = await _firestore.collection('settings').doc('app').get();
      final currency = snapshot.data()?['homeCurrency'] as String?;
      return currency?.isNotEmpty == true ? currency! : 'PHP';
    } on FirebaseException {
      rethrow;
    } catch (_) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unknown',
        message: 'Could not load app settings.',
      );
    }
  }

  Future<void> setHomeCurrency(String currencyCode) async {
    try {
      await _firestore.collection('settings').doc('app').set(
        <String, dynamic>{
          'homeCurrency': currencyCode,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } on FirebaseException {
      rethrow;
    } catch (_) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unknown',
        message: 'Could not save home currency.',
      );
    }
  }

  Future<void> clearAppData() async {
    for (final collectionName in const <String>['wallets', 'transactions', 'favorite_pairs']) {
      final snapshot = await _firestore.collection(collectionName).get();
      final batch = _firestore.batch();
      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
    await _firestore.collection('settings').doc('app').delete();
  }
}
