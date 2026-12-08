import 'package:cloud_firestore/cloud_firestore.dart';

// FavoritePairService stores base/target pairs in the favorite_pairs collection.
class FavoritePairService {
  FavoritePairService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<String>> watchPairs() {
    return _firestore.collection('favorite_pairs').snapshots().map((snapshot) {
      final pairs = snapshot.docs.map((document) {
        final data = document.data();
        final base = data['base'] as String? ?? '';
        final target = data['target'] as String? ?? '';
        return '$base/$target';
      }).where((pair) => pair != '/').toList();
      pairs.sort();
      return pairs;
    });
  }

  Future<void> addPair(String base, String target) async {
    await _firestore.collection('favorite_pairs').doc('${base}_$target').set(<String, dynamic>{
      'base': base,
      'target': target,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removePair(String base, String target) async {
    await _firestore.collection('favorite_pairs').doc('${base}_$target').delete();
  }
}
